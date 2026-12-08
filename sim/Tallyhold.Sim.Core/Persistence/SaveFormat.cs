using System.Globalization;
using System.Text;
using System.Text.Json;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Simulation;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Persistence;

/// <summary>
/// The save file, version 6 (brief 7.3). Every number is a base-ten integer. The RNG state is a base-ten string,
/// because it is a 64-bit value and JavaScript and jq lose precision above 2^53.
/// Version 2 adds the hive weights (brief 6.9). Version 3 adds the edited tag a debug save editor writes
/// (brief 7.5). Version 4 adds the shop and job output heads. Versions 1 to 3 still load; older versions get zero
/// choice weights, and versions 1 and 2 also lack the tag, which defaults to off. Version 5 adds the rent level the
/// player chose; versions 1 to 4 load at the balance's starting rent level. Version 6 adds the elevator's capacity and
/// cars; versions 1 to 5 load at the starting values. Version 7 adds the landmarks built; versions 1 to 6 load with none.
/// Writing is deterministic: fixed field order, fixed indentation, lists in their stored order. Saving a loaded
/// game again gives the same bytes.
/// </summary>
public static class SaveFormat
{
    public const int Version = 7;

    /// <summary>The version before the hive. It can be read, but it is never written.</summary>
    public const int LegacyVersion = 1;

    /// <summary>Stable reason codes for saving and loading. The front-end shows these, and tests assert them.</summary>
    public static class Reasons
    {
        public const string Ok = "ok";
        public const string Missing = "missing";
        public const string Unreadable = "unreadable";
        public const string UnsupportedVersion = "unsupported_version";
        public const string Invalid = "invalid";
        public const string HashMismatch = "hash_mismatch";
        public const string IoError = "io_error";
    }

    public static string Write(Simulation.Simulation sim)
    {
        var s = sim.State;
        var stream = new MemoryStream();
        using (var w = new Utf8JsonWriter(stream, new JsonWriterOptions { Indented = true }))
        {
            w.WriteStartObject();
            w.WriteNumber("schemaVersion", Version);
            w.WriteBoolean("edited", s.Edited);
            w.WriteNumber("day", s.Day);
            w.WriteNumber("coins", s.Wallet.Coins);
            w.WriteNumber("elevatorSpeed", s.Elevator.Speed);
            w.WriteNumber("elevatorCapacity", s.Elevator.Capacity);
            w.WriteNumber("elevatorCars", s.Elevator.Cars);
            w.WriteNumber("landmarks", s.Landmarks);
            w.WriteNumber("rentLevel", s.RentLevel);
            w.WriteString("rng", s.Rng.State.ToString(CultureInfo.InvariantCulture));
            w.WriteNumber("nextFloorId", s.NextFloorId);
            w.WriteNumber("nextResidentId", s.NextResidentId);

            w.WriteStartArray("pendingEvents");
            foreach (var ev in s.PendingEvents)
            {
                w.WriteStartObject();
                w.WriteString("type", ev.Type);
                w.WriteNumber("day", ev.Day);
                w.WriteEndObject();
            }
            w.WriteEndArray();

            w.WriteStartArray("floors");
            foreach (var f in s.Floors) WriteFloor(w, f);
            w.WriteEndArray();

            w.WriteStartArray("residents");
            foreach (var r in s.Residents)
            {
                w.WriteStartObject();
                w.WriteNumber("id", r.Id);
                w.WriteNumber("home", r.HomeFloorId);
                w.WriteNumber("satisfaction", r.Satisfaction.Raw);
                if (r.JobFloorId is int job) w.WriteNumber("job", job);
                else w.WriteNull("job");
                w.WriteEndObject();
            }
            w.WriteEndArray();

            w.WriteStartObject("hive");
            w.WriteStartArray("hiddenWeights");
            foreach (int weight in s.Hive.HiddenWeights) w.WriteNumberValue(weight);
            w.WriteEndArray();
            w.WriteStartArray("outputWeights");
            foreach (int weight in s.Hive.OutputWeights) w.WriteNumberValue(weight);
            w.WriteEndArray();
            w.WriteStartArray("shopWeights");
            foreach (int weight in s.Hive.ShopWeights) w.WriteNumberValue(weight);
            w.WriteEndArray();
            w.WriteStartArray("jobWeights");
            foreach (int weight in s.Hive.JobWeights) w.WriteNumberValue(weight);
            w.WriteEndArray();
            w.WriteEndObject();

            w.WriteString("stateHash", TowerHash.Of(s));
            w.WriteEndObject();
        }
        return Encoding.UTF8.GetString(stream.ToArray()) + "\n";
    }

    /// <summary>True when the text is JSON with an object at the top. Says nothing about the contents.</summary>
    public static bool IsWellFormed(string text)
    {
        try
        {
            using var doc = JsonDocument.Parse(text);
            return doc.RootElement.ValueKind == JsonValueKind.Object;
        }
        catch (JsonException)
        {
            return false;
        }
    }

    private static void WriteFloor(Utf8JsonWriter w, Floor f)
    {
        w.WriteStartObject();
        w.WriteNumber("id", f.Id);
        w.WriteString("kind", f.Kind);
        w.WriteNumber("capacity", f.Capacity);
        w.WriteNumber("jobs", f.Jobs);
        if (f.Shop is not null)
        {
            // Shop gauges are stored at full accumulator precision, the same values the hash covers.
            w.WriteNumber("stock", f.Shop.Stock.Raw);
            w.WriteNumber("demand", f.Shop.Demand.Raw);
        }
        w.WriteEndObject();
    }
}
