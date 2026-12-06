using System.Text.Json.Nodes;
using System.Text.RegularExpressions;
using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Tower;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Save and load in memory: round trips, byte-identical re-saves, mid-day saves, and rejected files.</summary>
public class SaveTests
{
    private static (CoreSim Sim, Balance Balance, Tallyhold.Sim.Core.Rules.RuleEngine Rules) NewGame()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(20260512, b with { StartingCoins = 10_000 }, r);
        return (sim, b, r);
    }

    /// <summary>A game with homes, an office with staff, a shop, and several days played.</summary>
    private static CoreSim PlayedGame(out Balance balance, out Tallyhold.Sim.Core.Rules.RuleEngine rules)
    {
        var (sim, b, r) = NewGame();
        balance = b;
        rules = r;
        sim.PlaceFloor("home");
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        sim.PlaceFloor("cafe");
        for (int day = 0; day < 4; day++) sim.EndDay();
        sim.StaffOffice(sim.State.Floors.First(f => f.IsOffice).Id);
        sim.EndDay();
        return sim;
    }

    private static CoreSim Load(string json, Balance balance, Tallyhold.Sim.Core.Rules.RuleEngine rules)
    {
        var result = SaveReader.Read(json, balance, rules);
        Assert.True(result.Accepted, result.Reason + ": " + result.Detail);
        return result.Game!;
    }

    [Fact]
    public void A_loaded_game_has_the_same_hash_and_saves_to_the_same_bytes()
    {
        var sim = PlayedGame(out var b, out var r);
        string json = SaveFormat.Write(sim);

        var loaded = Load(json, b, r);

        Assert.Equal(TowerHash.Of(sim.State), TowerHash.Of(loaded.State));
        Assert.Equal(json, SaveFormat.Write(loaded));
    }

    [Fact]
    public void A_save_taken_mid_day_resumes_to_the_same_hash_after_the_next_day()
    {
        var (sim, b, r) = NewGame();
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        sim.State.Residents.Add(new Tallyhold.Sim.Core.Residents.Resident(sim.State.NextResidentId++, 1, 50));
        // The floor_built events are still pending: the save must carry them.
        string json = SaveFormat.Write(sim);
        var loaded = Load(json, b, r);

        for (int day = 0; day < 3; day++)
        {
            var a = sim.EndDay();
            var c = loaded.EndDay();
            Assert.Equal(a.Arrivals, c.Arrivals);
            Assert.Equal(a.RuleFirings, c.RuleFirings);
            Assert.Equal(TowerHash.Of(sim.State), TowerHash.Of(loaded.State));
        }
    }

    [Fact]
    public void Commands_after_loading_keep_both_games_in_step()
    {
        var sim = PlayedGame(out var b, out var r);
        var loaded = Load(SaveFormat.Write(sim), b, r);
        int office = sim.State.Floors.First(f => f.IsOffice).Id;

        Assert.Equal(sim.StaffOffice(office).Reason, loaded.StaffOffice(office).Reason);
        Assert.Equal(sim.EndDay().Income, loaded.EndDay().Income);
        Assert.Equal(TowerHash.Of(sim.State), TowerHash.Of(loaded.State));
    }

    [Fact]
    public void Gauges_keep_their_hidden_accumulator()
    {
        var sim = PlayedGame(out var b, out var r);
        var resident = sim.State.Residents[0];
        resident.Satisfaction.Add(3);
        int raw = resident.Satisfaction.Raw;

        var loaded = Load(SaveFormat.Write(sim), b, r);

        Assert.Equal(raw, loaded.State.Residents[0].Satisfaction.Raw);
    }

    [Fact]
    public void The_random_stream_continues_from_the_saved_state()
    {
        var sim = PlayedGame(out var b, out var r);
        var loaded = Load(SaveFormat.Write(sim), b, r);

        Assert.Equal(sim.State.Rng.NextU64(), loaded.State.Rng.NextU64());
    }

    [Fact]
    public void Writing_uses_only_integers_and_a_string_for_the_random_state()
    {
        string json = SaveFormat.Write(PlayedGame(out _, out _));

        Assert.Contains("\"schemaVersion\": 4", json);
        Assert.Contains("\"edited\": false", json);
        Assert.Matches("\"rng\": \"[0-9]+\"", json);
        Assert.DoesNotMatch("\\d\\.\\d", json);
    }

    [Theory]
    [InlineData("coins", "-1", "'coins'")]
    [InlineData("satisfaction", "150", "'satisfaction'")]
    [InlineData("elevatorSpeed", "99", "'elevatorSpeed'")]
    [InlineData("coins", "1.5", "'coins'")]
    [InlineData("schemaVersion", "5", "")]
    [InlineData("rng", "\"0\"", "'rng'")]
    public void A_bad_field_is_rejected_with_its_name(string key, string value, string named)
    {
        var sim = PlayedGame(out var b, out var r);
        string json = SaveFormat.Write(sim);
        var pattern = new Regex("\"" + key + "\": [^,\\n]*");
        Assert.True(pattern.IsMatch(json), "test setup: no field " + key);
        string edited = pattern.Replace(json, "\"" + key + "\": " + value, 1);

        var result = SaveReader.Read(edited, b, r);

        Assert.False(result.Accepted);
        Assert.Contains(result.Reason, new[] { SaveFormat.Reasons.Invalid, SaveFormat.Reasons.UnsupportedVersion });
        if (named.Length > 0) Assert.Contains(named, result.Detail);
    }

    [Fact]
    public void An_unknown_floor_kind_is_rejected()
    {
        var (b, r) = (TestData.Load().Balance, TestData.Load().Rules);
        var sim = PlayedGame(out _, out _);
        string json = SaveFormat.Write(sim).Replace("\"kind\": \"home\"", "\"kind\": \"observatory\"");

        var result = SaveReader.Read(json, b, r);

        Assert.Equal(SaveFormat.Reasons.Invalid, result.Reason);
        Assert.Contains("observatory", result.Detail);
    }

    [Fact]
    public void The_edited_tag_round_trips_and_defaults_off()
    {
        var sim = PlayedGame(out var b, out var r);
        var loaded = Load(SaveFormat.Write(sim), b, r);
        Assert.False(loaded.State.Edited);

        loaded.State.Edited = true;
        var again = Load(SaveFormat.Write(loaded), b, r);

        Assert.True(again.State.Edited);
        Assert.Contains("\"edited\": true", SaveFormat.Write(again));
    }

    [Fact]
    public void A_version_2_save_loads_with_the_edited_tag_off()
    {
        var sim = PlayedGame(out var b, out var r);
        var root = JsonNode.Parse(SaveFormat.Write(sim))!.AsObject();
        root["schemaVersion"] = 2;
        root.Remove("edited");
        root["stateHash"] = TowerHash.OfV3(sim.State);

        var loaded = Load(root.ToJsonString(), b, r);

        Assert.False(loaded.State.Edited);
        Assert.Equal(TowerHash.OfV3(sim.State), TowerHash.OfV3(loaded.State));
    }

    [Fact]
    public void A_hash_that_does_not_match_the_state_is_rejected()
    {
        var (sim, b, r) = NewGame();
        string json = SaveFormat.Write(sim);
        string hash = TowerHash.Of(sim.State);
        string tampered = json.Replace(hash, "0000000000000000");

        Assert.Equal(SaveFormat.Reasons.HashMismatch, SaveReader.Read(tampered, b, r).Reason);
    }

    [Fact]
    public void Text_that_is_not_json_is_unreadable()
    {
        var (_, b, r) = NewGame();

        Assert.Equal(SaveFormat.Reasons.Unreadable, SaveReader.Read("{ not json", b, r).Reason);
    }
}
