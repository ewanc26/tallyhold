using System.Globalization;
using System.Text.Json;
using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Events;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Quantise;
using Tallyhold.Sim.Core.Random;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Rules;
using Tallyhold.Sim.Core.Tower;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Core.Persistence;

/// <summary>The outcome of a load. Game is set only when Accepted. Source names the file that was used.</summary>
public sealed record LoadResult(bool Accepted, string Reason, string Detail, string Source, CoreSim? Game);

/// <summary>
/// Reads a save into a simulation. Every field is checked before anything is built, so a hand-edited value fails
/// with a reason rather than being clamped by Gauge or Elevator. The stored hash is the last check.
/// </summary>
public static class SaveReader
{
    public static LoadResult Read(string text, Balance balance, RuleEngine rules) =>
        Read(text, balance, rules, checkHash: true);

    /// <summary>Reads a save, optionally without checking the stored hash. The debug save editor uses the
    /// unchecked path to validate an edited document and then writes a fresh hash.</summary>
    internal static LoadResult Read(string text, Balance balance, RuleEngine rules, bool checkHash)
    {
        JsonDocument doc;
        try
        {
            doc = JsonDocument.Parse(text);
        }
        catch (JsonException e)
        {
            return Fail(SaveFormat.Reasons.Unreadable, e.Message);
        }

        using (doc)
        {
            try
            {
                return Build(doc.RootElement, balance, rules, checkHash);
            }
            catch (SaveInvalidException e)
            {
                return Fail(e.Reason, e.Message);
            }
        }
    }

    private static LoadResult Build(JsonElement root, Balance balance, RuleEngine rules, bool checkHash)
    {
        if (root.ValueKind != JsonValueKind.Object)
            throw new SaveInvalidException(SaveFormat.Reasons.Invalid, "the save must be a JSON object");
        int version = Int(root, "schemaVersion", 0, int.MaxValue);
        if (version < SaveFormat.LegacyVersion || version > SaveFormat.Version)
            throw new SaveInvalidException(SaveFormat.Reasons.UnsupportedVersion,
                "only schemaVersion " + SaveFormat.LegacyVersion + " to " + SaveFormat.Version + " can be read");

        // A version 1 save has no hive. It gets the initial weights, which are the same for every load.
        // Versions 2 and 3 have only the leave head; their shop and job heads start at zero.
        bool legacy = version == SaveFormat.LegacyVersion;
        bool choiceless = version < 4;
        var hive = legacy
            ? HiveNetwork.Initial(balance.RequireHive())
            : ReadHive(root, balance.RequireHive(), choiceless);

        var state = new TowerState(
            DeterministicRng.FromState(ParseRng(root)),
            new Wallet(Long(root, "coins", 0, long.MaxValue)),
            ReadElevator(root, version, balance),
            hive)
        {
            Day = Int(root, "day", 0, int.MaxValue),
            Edited = ReadEdited(root),
            NextFloorId = Int(root, "nextFloorId", 1, int.MaxValue),
            NextResidentId = Int(root, "nextResidentId", 1, int.MaxValue),
            // Versions 1 to 4 predate the rent lever, so they load at the balance's starting level.
            RentLevel = version >= 5 ? Int(root, "rentLevel", 0, balance.RentLevels.Count - 1) : balance.StartingRentLevel,
            // Versions 1 to 6 predate landmarks, so they load with none.
            Landmarks = version >= 7 ? Int(root, "landmarks", 0, balance.MaxLandmarks) : 0,
        };

        foreach (var e in Array(root, "pendingEvents"))
            state.PendingEvents.Add(new SimEvent(Str(e, "type"), Int(e, "day", 0, int.MaxValue)));

        var floors = ReadFloors(root, state, balance);
        ReadResidents(root, state, floors);

        string stored = Str(root, "stateHash");
        if (checkHash)
        {
            string actual = legacy
                ? TowerHash.OfLegacy(state)
                : choiceless ? TowerHash.OfV3(state)
                : version == 4 ? TowerHash.OfV4(state)
                : version == 5 ? TowerHash.OfV5(state)
                : version == 6 ? TowerHash.OfV6(state) : TowerHash.Of(state);
            if (stored != actual)
                throw new SaveInvalidException(SaveFormat.Reasons.HashMismatch,
                    $"stored hash {stored} does not match the state {actual}");
        }

        return new LoadResult(true, SaveFormat.Reasons.Ok, string.Empty, string.Empty, new CoreSim(state, balance, rules));
    }

    /// <summary>Versions 1 to 5 predate the capacity and cars, so they load with the balance's starting values.</summary>
    private static Elevator ReadElevator(JsonElement root, int version, Balance balance)
    {
        bool current = version >= 6;
        return new Elevator(
            Int(root, "elevatorSpeed", 1, balance.MaxElevatorSpeed), balance.MaxElevatorSpeed,
            current ? Int(root, "elevatorCapacity", 1, balance.MaxElevatorCapacity) : balance.StartingElevatorCapacity,
            balance.MaxElevatorCapacity,
            current ? Int(root, "elevatorCars", 1, balance.MaxElevatorCars) : balance.StartingElevatorCars,
            balance.MaxElevatorCars);
    }

    private static Dictionary<int, Floor> ReadFloors(JsonElement root, TowerState state, Balance balance)
    {
        var floors = new Dictionary<int, Floor>();
        foreach (var f in Array(root, "floors"))
        {
            int id = Int(f, "id", 1, int.MaxValue);
            if (floors.ContainsKey(id)) throw Invalid($"floor id {id} appears twice");
            if (id >= state.NextFloorId) throw Invalid($"floor id {id} is at or above nextFloorId");

            string kind = Str(f, "kind");
            int capacity = Int(f, "capacity", 0, int.MaxValue);
            int jobs = Int(f, "jobs", 0, int.MaxValue);
            Floor floor;
            if (f.TryGetProperty("stock", out _))
            {
                if (!balance.Shops.ContainsKey(kind))
                    throw Invalid($"floor {id} has shop gauges but '{kind}' is not a shop type");
                var shop = new ShopState(Int(f, "stock", 0, Scale.Max), Int(f, "demand", 0, Scale.Max));
                floor = new Floor(id, kind, capacity, jobs, shop);
            }
            else
            {
                if (!balance.Floors.ContainsKey(kind))
                    throw Invalid($"floor {id} kind '{kind}' is not a floor kind in the balance file");
                floor = new Floor(id, kind, capacity, jobs);
            }
            floors.Add(id, floor);
            state.Floors.Add(floor);
        }
        return floors;
    }

    private static void ReadResidents(JsonElement root, TowerState state, Dictionary<int, Floor> floors)
    {
        var ids = new HashSet<int>();
        foreach (var r in Array(root, "residents"))
        {
            int id = Int(r, "id", 1, int.MaxValue);
            if (!ids.Add(id)) throw Invalid($"resident id {id} appears twice");
            if (id >= state.NextResidentId) throw Invalid($"resident id {id} is at or above nextResidentId");

            int home = Int(r, "home", 1, int.MaxValue);
            if (!floors.TryGetValue(home, out var homeFloor) || homeFloor.IsShop)
                throw Invalid($"resident {id} lives on floor {home}, which is not a home-capable floor");

            var resident = new Resident(id, home, Int(r, "satisfaction", Scale.Min, Scale.Max));
            if (r.TryGetProperty("job", out var job) && job.ValueKind != JsonValueKind.Null)
            {
                int jobFloor = Int(r, "job", 1, int.MaxValue);
                if (!floors.TryGetValue(jobFloor, out var office) || !office.IsOffice)
                    throw Invalid($"resident {id} works at floor {jobFloor}, which is not an office");
                resident.JobFloorId = jobFloor;
            }
            state.Residents.Add(resident);
        }

        foreach (var office in floors.Values.Where(f => f.IsOffice))
        {
            int filled = state.Residents.Count(r => r.JobFloorId == office.Id);
            if (filled > office.Jobs)
                throw Invalid($"office {office.Id} has {filled} staff for {office.Jobs} posts");
        }
    }

    /// <summary>
    /// Reads the hive weights of a version 2 or later save. Each list must match the data's shape, and each weight
    /// must be in range. A version 2 or 3 save has only the leave output; the choice heads start at zero.
    /// </summary>
    private static HiveNetwork ReadHive(JsonElement root, HiveSpec spec, bool choiceless)
    {
        if (!root.TryGetProperty("hive", out var hive) || hive.ValueKind != JsonValueKind.Object)
            throw Invalid("'hive' must be an object");

        int[] hidden = Weights(hive, "hiddenWeights", spec.HiddenSize * HiveNetwork.InputCount, spec.WeightLimit);
        int[] output = Weights(hive, "outputWeights", spec.HiddenSize + 1, spec.WeightLimit);
        if (choiceless) return new HiveNetwork(spec, hidden, output);

        int[] shop = Weights(hive, "shopWeights", spec.HiddenSize + 1, spec.WeightLimit);
        int[] job = Weights(hive, "jobWeights", spec.HiddenSize + 1, spec.WeightLimit);
        return new HiveNetwork(spec, hidden, output, shop, job);
    }

    private static int[] Weights(JsonElement hive, string name, int count, int limit)
    {
        if (!hive.TryGetProperty(name, out var list) || list.ValueKind != JsonValueKind.Array || list.GetArrayLength() != count)
            throw Invalid($"'{name}' must be a list of {count} integers");

        var weights = new int[count];
        int at = 0;
        foreach (var w in list.EnumerateArray())
        {
            if (!w.TryGetInt32(out int value) || value < -limit || value > limit)
                throw Invalid($"'{name}' must hold integers from {-limit} to {limit}");
            weights[at++] = value;
        }
        return weights;
    }

    /// <summary>The edited tag is optional so version 1 and 2 saves load. A present tag must be a boolean.</summary>
    private static bool ReadEdited(JsonElement root)
    {
        if (!root.TryGetProperty("edited", out var value))
            return false;
        if (value.ValueKind != JsonValueKind.True && value.ValueKind != JsonValueKind.False)
            throw Invalid("'edited' must be a boolean");
        return value.GetBoolean();
    }

    private static ulong ParseRng(JsonElement root)
    {
        string text = Str(root, "rng");
        bool digits = text.Length is > 0 and <= 20 && text.All(char.IsAsciiDigit);
        if (!digits || !ulong.TryParse(text, NumberStyles.None, CultureInfo.InvariantCulture, out ulong value) || value == 0)
            throw Invalid("'rng' must be a non-zero base-ten 64-bit integer, as a string");
        return value;
    }

    private static int Int(JsonElement obj, string name, int min, int max)
    {
        if (!obj.TryGetProperty(name, out var v) || !v.TryGetInt32(out int i) || i < min || i > max)
            throw Invalid($"'{name}' must be an integer from {min} to {max}");
        return i;
    }

    private static long Long(JsonElement obj, string name, long min, long max)
    {
        if (!obj.TryGetProperty(name, out var v) || !v.TryGetInt64(out long i) || i < min || i > max)
            throw Invalid($"'{name}' must be an integer from {min} to {max}");
        return i;
    }

    private static string Str(JsonElement obj, string name)
    {
        if (!obj.TryGetProperty(name, out var v) || v.ValueKind != JsonValueKind.String || string.IsNullOrWhiteSpace(v.GetString()))
            throw Invalid($"'{name}' must be a non-empty string");
        return v.GetString()!;
    }

    private static IEnumerable<JsonElement> Array(JsonElement obj, string name)
    {
        if (!obj.TryGetProperty(name, out var v) || v.ValueKind != JsonValueKind.Array)
            throw Invalid($"'{name}' must be a list");
        return v.EnumerateArray();
    }

    private static SaveInvalidException Invalid(string message) =>
        new(SaveFormat.Reasons.Invalid, message);

    private static LoadResult Fail(string reason, string detail) =>
        new(false, reason, detail, string.Empty, null);

    private sealed class SaveInvalidException(string reason, string message) : Exception(message)
    {
        public string Reason { get; } = reason;
    }
}
