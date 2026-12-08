using System.Text.Json;
using Tallyhold.Sim.Core.Debugging;
using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Rules;
using Tallyhold.Sim.Core.Simulation;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Headless replay: commands reproduce a run, a saved state compares, and expected hashes name the divergence.</summary>
public class ReplayTests
{
    private const string CommandJson =
        "[{\"type\":\"place_floor\",\"kind\":\"home\"},{\"type\":\"end_day\"}," +
        "{\"type\":\"place_floor\",\"kind\":\"cafe\"},{\"type\":\"end_day\"}]";

    private static string ReplayJson(IEnumerable<object>? expected = null)
    {
        var document = new Dictionary<string, object>
        {
            ["schemaVersion"] = 1,
            ["seed"] = "42",
            ["commands"] = JsonSerializer.Deserialize<JsonElement>(CommandJson),
        };
        if (expected is not null) document["expectedHashes"] = expected;
        return JsonSerializer.Serialize(document);
    }

    private static (Balance Balance, RuleEngine Rules) Data() => TestData.Load();

    [Fact]
    public void A_replay_runs_its_commands_and_records_each_day_hash()
    {
        var (b, r) = Data();

        var result = Replay.Run(ReplayJson(), null, b, r);

        Assert.True(result.Accepted, result.Detail);
        Assert.Equal(2, result.Day);
        Assert.Equal(2, result.DayHashes.Count);
        Assert.Equal(4, result.Commands.Count);
        Assert.True(result.Commands.All(c => c.Accepted));
        Assert.False(result.Compared);
    }

    [Fact]
    public void A_replay_matches_a_saved_state_from_the_same_commands()
    {
        var (b, r) = Data();
        var sim = new CoreSim(42, b, r);
        sim.PlaceFloor("home");
        sim.EndDay();
        sim.PlaceFloor("cafe");
        sim.EndDay();
        string save = SaveFormat.Write(sim);

        var result = Replay.Run(ReplayJson(), save, b, r);

        Assert.True(result.Accepted);
        Assert.True(result.Compared);
        Assert.True(result.Match, result.Detail);
        Assert.Equal(-1, result.FirstDivergenceDay);
    }

    [Fact]
    public void A_replay_reports_when_the_saved_state_differs()
    {
        var (b, r) = Data();
        var sim = new CoreSim(43, b, r);
        sim.PlaceFloor("home");
        sim.EndDay();
        sim.PlaceFloor("cafe");
        sim.EndDay();

        var result = Replay.Run(ReplayJson(), SaveFormat.Write(sim), b, r);

        Assert.True(result.Accepted);
        Assert.True(result.Compared);
        Assert.False(result.Match);
        Assert.Contains("save has day", result.Detail);
    }

    [Fact]
    public void Expected_hashes_name_the_first_divergent_day()
    {
        var (b, r) = Data();
        var first = Replay.Run(ReplayJson(), null, b, r);
        var expected = first.DayHashes
            .Select(h => new { day = h.Day, hash = h.Hash })
            .ToList();

        var match = Replay.Run(ReplayJson(expected), null, b, r);
        Assert.True(match.Match);
        Assert.Equal(-1, match.FirstDivergenceDay);
        Assert.True(match.Compared);

        expected[0] = new { day = expected[0].day, hash = "0000000000000000" };
        var mismatch = Replay.Run(ReplayJson(expected), null, b, r);
        Assert.False(mismatch.Match);
        Assert.Equal(0, mismatch.FirstDivergenceDay);
    }

    [Fact]
    public void A_staff_office_command_can_omit_the_floor_for_the_hive_choice()
    {
        var (b, r) = Data();
        string replay = "{\"schemaVersion\":1,\"seed\":\"42\",\"commands\":[" +
            "{\"type\":\"place_floor\",\"kind\":\"home\"}," +
            "{\"type\":\"place_floor\",\"kind\":\"office\"}," +
            "{\"type\":\"staff_office\"}]}";

        var result = Replay.Run(replay, null, b, r);

        Assert.True(result.Accepted, result.Detail);
        Assert.Equal(3, result.Commands.Count);
        Assert.False(result.Commands[2].Accepted);
        Assert.Equal(ReasonCodes.NoUnemployedResidents, result.Commands[2].Reason);
    }

    [Fact]
    public void A_replay_runs_the_rent_capacity_car_and_landmark_commands()
    {
        var (b0, r) = Data();
        var b = b0 with { StartingCoins = 1_000_000 };
        string replay = "{\"schemaVersion\":1,\"seed\":\"42\",\"commands\":[" +
            "{\"type\":\"place_floor\",\"kind\":\"home\"}," +
            "{\"type\":\"set_rent_level\",\"level\":2}," +
            "{\"type\":\"end_day\"}," +
            "{\"type\":\"upgrade_elevator_capacity\"}," +
            "{\"type\":\"add_elevator_car\"}," +
            "{\"type\":\"build_landmark\"}," +
            "{\"type\":\"end_day\"}]}";

        var result = Replay.Run(replay, null, b, r);

        Assert.True(result.Accepted, result.Detail);
        Assert.Equal(new[] { "place_floor", "set_rent_level", "end_day", "upgrade_elevator_capacity",
            "add_elevator_car", "build_landmark", "end_day" }, result.Commands.Select(c => c.Type).ToArray());
        Assert.True(result.Commands.All(c => c.Accepted), string.Join(", ", result.Commands.Select(c => c.Reason)));
    }

    [Fact]
    public void A_replay_of_the_new_commands_matches_the_same_run_saved()
    {
        var (b0, r) = Data();
        var b = b0 with { StartingCoins = 1_000_000 };
        var sim = new CoreSim(42, b, r);
        sim.PlaceFloor("home");
        sim.SetRentLevel(2);
        sim.EndDay();
        sim.UpgradeElevatorCapacity();
        sim.AddElevatorCar();
        sim.BuildLandmark();
        sim.EndDay();
        string save = SaveFormat.Write(sim);
        string replay = "{\"schemaVersion\":1,\"seed\":\"42\",\"commands\":[" +
            "{\"type\":\"place_floor\",\"kind\":\"home\"}," +
            "{\"type\":\"set_rent_level\",\"level\":2}," +
            "{\"type\":\"end_day\"}," +
            "{\"type\":\"upgrade_elevator_capacity\"}," +
            "{\"type\":\"add_elevator_car\"}," +
            "{\"type\":\"build_landmark\"}," +
            "{\"type\":\"end_day\"}]}";

        var result = Replay.Run(replay, save, b, r);

        Assert.True(result.Accepted, result.Detail);
        Assert.True(result.Compared);
        Assert.True(result.Match, result.Detail);
    }

    [Fact]
    public void A_refused_landmark_replay_command_is_recorded_with_its_reason()
    {
        var (b, r) = Data();
        string replay = "{\"schemaVersion\":1,\"seed\":\"42\",\"commands\":[{\"type\":\"build_landmark\"}]}";

        var result = Replay.Run(replay, null, b, r);

        Assert.True(result.Accepted, result.Detail);
        Assert.False(result.Commands[0].Accepted);
        Assert.Equal(ReasonCodes.InsufficientCoins, result.Commands[0].Reason);
    }

    [Fact]
    public void A_set_rent_level_command_needs_an_integer_level()
    {
        var (b, r) = Data();
        string replay = "{\"schemaVersion\":1,\"seed\":\"42\",\"commands\":[{\"type\":\"set_rent_level\"}]}";

        var result = Replay.Run(replay, null, b, r);

        Assert.False(result.Accepted);
        Assert.Equal(SaveFormat.Reasons.Invalid, result.Reason);
        Assert.Contains("needs an integer 'level'", result.Detail);
    }

    [Fact]
    public void An_unknown_command_is_rejected()
    {
        var (b, r) = Data();
        string replay = "{\"schemaVersion\":1,\"seed\":\"42\",\"commands\":[{\"type\":\"teleport\"}]}";

        var result = Replay.Run(replay, null, b, r);

        Assert.False(result.Accepted);
        Assert.Equal(SaveFormat.Reasons.Invalid, result.Reason);
        Assert.Contains("teleport", result.Detail);
    }

    [Theory]
    [InlineData("{\"schemaVersion\":1,\"seed\":\"-1\",\"commands\":[]}")]
    [InlineData("{\"schemaVersion\":1,\"seed\":\"x\",\"commands\":[]}")]
    [InlineData("{\"schemaVersion\":2,\"seed\":\"1\",\"commands\":[]}")]
    [InlineData("{\"schemaVersion\":1,\"seed\":\"1\"}")]
    public void A_bad_replay_document_is_rejected(string replay)
    {
        var (b, r) = Data();

        var result = Replay.Run(replay, null, b, r);

        Assert.False(result.Accepted);
        Assert.Equal(SaveFormat.Reasons.Invalid, result.Reason);
    }
}
