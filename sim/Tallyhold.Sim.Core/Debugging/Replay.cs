using System.Globalization;
using System.Text.Json;
using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Rules;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Core.Debugging;

/// <summary>A state hash recorded after one resolved day.</summary>
public sealed record DayHash(int Day, string Hash);

/// <summary>One command in a replay, with the result the simulation gave it.</summary>
public sealed record ReplayCommand(string Type, bool Accepted, string Reason);

/// <summary>
/// The outcome of a replay. Compared says whether a saved state or expected hashes were supplied; Match says
/// whether every comparison agreed. FirstDivergenceDay is -1 when nothing diverged.
/// </summary>
public sealed record ReplayResult(
    bool Accepted,
    string Reason,
    string Detail,
    int Day,
    string StateHash,
    IReadOnlyList<DayHash> DayHashes,
    IReadOnlyList<ReplayCommand> Commands,
    bool Compared,
    bool Match,
    int FirstDivergenceDay);

/// <summary>
/// A headless replay (brief 7.5): a seed and a command list run again, with every resolved day's hash recorded.
/// It can compare the final state with a saved game and the day hashes with the expected list from a diagnostics
/// run, which names the first day that diverged.
///
/// Replay schema version 1:
///   seed: "42",
///   commands: [{type: "place_floor", kind: "home"}, {type: "end_day"}, ...],
///   expectedHashes: [{day: 0, hash: "..."}]   (optional)
/// Command types are place_floor, upgrade_elevator, restock_shop, staff_office, set_rent_level (with an integer
/// 'level'), upgrade_elevator_capacity, add_elevator_car, build_landmark and end_day. A staff_office command may omit
/// floorId to let the hive choose the office and resident; with floorId it uses that office.
/// </summary>
public static class Replay
{
    public const int SchemaVersion = 1;

    public static ReplayResult Run(string replayText, string? saveText, Balance balance, RuleEngine rules)
    {
        JsonDocument doc;
        try
        {
            doc = JsonDocument.Parse(replayText);
        }
        catch (JsonException e)
        {
            return Fail(SaveFormat.Reasons.Unreadable, e.Message);
        }

        using (doc)
        {
            var root = doc.RootElement;
            if (root.ValueKind != JsonValueKind.Object)
                return Fail(SaveFormat.Reasons.Invalid, "the replay must be a JSON object");
            if (!root.TryGetProperty("schemaVersion", out var schema) || !schema.TryGetInt32(out int version)
                || version != SchemaVersion)
                return Fail(SaveFormat.Reasons.Invalid, $"'schemaVersion' must be the integer {SchemaVersion}");
            if (!root.TryGetProperty("seed", out var seedValue) || seedValue.ValueKind != JsonValueKind.String
                || !ulong.TryParse(seedValue.GetString(), NumberStyles.None, CultureInfo.InvariantCulture, out ulong seed))
                return Fail(SaveFormat.Reasons.Invalid, "'seed' must be a base-ten 64-bit integer string");
            if (!root.TryGetProperty("commands", out var commands) || commands.ValueKind != JsonValueKind.Array)
                return Fail(SaveFormat.Reasons.Invalid, "'commands' must be a list");

            var expected = ReadExpected(root);
            if (expected is null)
                return Fail(SaveFormat.Reasons.Invalid, "'expectedHashes' must be a list of {day, hash} objects");

            var sim = new CoreSim(seed, balance, rules);
            var dayHashes = new List<DayHash>();
            var log = new List<ReplayCommand>();
            foreach (var command in commands.EnumerateArray())
            {
                var error = Execute(sim, command, dayHashes, log);
                if (error is not null) return Fail(SaveFormat.Reasons.Invalid, error);
            }

            var snapshot = sim.Snapshot();
            bool compared = saveText is not null || expected!.Count > 0;
            bool match = true;
            int divergence = -1;
            string detail = string.Empty;

            if (saveText is not null)
            {
                var loaded = SaveReader.Read(saveText, balance, rules);
                if (!loaded.Accepted)
                {
                    match = false;
                    detail = $"saved state rejected ({loaded.Reason}): {loaded.Detail}";
                }
                else if (loaded.Game!.State.Day != snapshot.Day
                         || loaded.Game.Snapshot().StateHash != snapshot.StateHash)
                {
                    match = false;
                    detail = $"replay ended at day {snapshot.Day} with hash {snapshot.StateHash}, " +
                             $"the save has day {loaded.Game.State.Day} with hash {loaded.Game.Snapshot().StateHash}";
                }
            }

            foreach (var want in expected!)
            {
                int found = dayHashes.FindIndex(d => d.Day == want.Day);
                if (found >= 0 && dayHashes[found].Hash == want.Hash) continue;
                match = false;
                if (divergence < 0 || want.Day < divergence) divergence = want.Day;
                detail = detail.Length > 0 ? detail : $"day {want.Day} diverged";
            }

            return new ReplayResult(true, SaveFormat.Reasons.Ok, detail, snapshot.Day, snapshot.StateHash,
                dayHashes, log, compared, match, divergence);
        }
    }

    /// <summary>Returns an error message, or null when the command ran (accepted or rejected).</summary>
    private static string? Execute(CoreSim sim, JsonElement command, List<DayHash> dayHashes,
        List<ReplayCommand> log)
    {
        if (command.ValueKind != JsonValueKind.Object)
            return "each command must be an object";
        if (!command.TryGetProperty("type", out var typeValue) || typeValue.ValueKind != JsonValueKind.String)
            return "'type' must be a string";
        string type = typeValue.GetString()!;
        switch (type)
        {
            case "place_floor":
                if (!command.TryGetProperty("kind", out var kindValue) || kindValue.ValueKind != JsonValueKind.String)
                    return "place_floor needs a string 'kind'";
                Record(log, type, sim.PlaceFloor(kindValue.GetString()!));
                return null;
            case "upgrade_elevator":
                Record(log, type, sim.UpgradeElevator());
                return null;
            case "set_rent_level":
                if (!command.TryGetProperty("level", out var levelValue) || !levelValue.TryGetInt32(out int level))
                    return "set_rent_level needs an integer 'level'";
                Record(log, type, sim.SetRentLevel(level));
                return null;
            case "upgrade_elevator_capacity":
                Record(log, type, sim.UpgradeElevatorCapacity());
                return null;
            case "add_elevator_car":
                Record(log, type, sim.AddElevatorCar());
                return null;
            case "build_landmark":
                Record(log, type, sim.BuildLandmark());
                return null;
            case "restock_shop":
                return WithFloorId(command, type, id => sim.RestockShop(id), log);
            case "staff_office":
                if (command.TryGetProperty("floorId", out _))
                    return WithFloorId(command, type, id => sim.StaffOffice(id), log);
                Record(log, type, sim.StaffOffice());
                return null;
            case "end_day":
                var report = sim.EndDay();
                var snapshot = sim.Snapshot();
                dayHashes.Add(new DayHash(report.Day, snapshot.StateHash));
                log.Add(new ReplayCommand(type, true, SaveFormat.Reasons.Ok));
                return null;
            default:
                return $"unknown command type '{type}'";
        }
    }

    private static string? WithFloorId(JsonElement command, string type,
        Func<int, Tallyhold.Sim.Core.Simulation.CommandResult> run, List<ReplayCommand> log)
    {
        if (!command.TryGetProperty("floorId", out var idValue) || !idValue.TryGetInt32(out int id))
            return $"{type} needs an integer 'floorId'";
        Record(log, type, run(id));
        return null;
    }

    private static void Record(List<ReplayCommand> log, string type,
        Tallyhold.Sim.Core.Simulation.CommandResult result) =>
        log.Add(new ReplayCommand(type, result.Accepted, result.Reason));

    private static List<DayHash>? ReadExpected(JsonElement root)
    {
        var expected = new List<DayHash>();
        if (!root.TryGetProperty("expectedHashes", out var list)) return expected;
        if (list.ValueKind != JsonValueKind.Array) return null;
        foreach (var item in list.EnumerateArray())
        {
            if (item.ValueKind != JsonValueKind.Object
                || !item.TryGetProperty("day", out var day) || !day.TryGetInt32(out int dayNumber) || dayNumber < 0
                || !item.TryGetProperty("hash", out var hash) || hash.ValueKind != JsonValueKind.String
                || string.IsNullOrWhiteSpace(hash.GetString()))
                return null;
            expected.Add(new DayHash(dayNumber, hash.GetString()!));
        }
        return expected;
    }

    private static ReplayResult Fail(string reason, string detail) =>
        new(false, reason, detail, 0, string.Empty,
            Array.Empty<DayHash>(), Array.Empty<ReplayCommand>(), false, false, -1);
}
