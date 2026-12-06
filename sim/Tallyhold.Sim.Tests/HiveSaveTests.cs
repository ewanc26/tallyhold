using System.Text.Json.Nodes;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Tower;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Save version 2 added the hive weights, version 3 the edited tag and version 4 the shop and job heads. Older saves still load.</summary>
public class HiveSaveTests
{
    private static string Fixture(string name) =>
        File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Fixtures", name));

    private static CoreSim Loaded(string json, out Tallyhold.Sim.Core.Economy.Balance balance)
    {
        var (b, r) = TestData.Load();
        balance = b;
        var result = SaveReader.Read(json, b, r);
        Assert.True(result.Accepted, result.Reason + ": " + result.Detail);
        return result.Game!;
    }

    [Fact]
    public void A_version_1_save_still_loads()
    {
        var game = Loaded(Fixture("save_v1.json"), out _);

        Assert.Equal(5, game.State.Day);
        Assert.Equal(2, game.State.Residents.Count);
    }

    [Fact]
    public void A_version_1_save_loads_with_the_initial_hive_weights_every_time()
    {
        var first = Loaded(Fixture("save_v1.json"), out var b);
        var second = Loaded(Fixture("save_v1.json"), out _);
        var initial = HiveNetwork.Initial(b.Hive!);

        Assert.Equal(initial.HiddenWeights, first.State.Hive.HiddenWeights);
        Assert.Equal(initial.OutputWeights, first.State.Hive.OutputWeights);
        Assert.Equal(initial.ShopWeights, first.State.Hive.ShopWeights);
        Assert.Equal(initial.JobWeights, first.State.Hive.JobWeights);
        Assert.Equal(TowerHash.Of(first.State), TowerHash.Of(second.State));
    }

    [Fact]
    public void A_version_1_save_re_saves_as_version_4_and_loads_to_the_same_hash()
    {
        var game = Loaded(Fixture("save_v1.json"), out _);
        string resaved = SaveFormat.Write(game);

        Assert.Contains("\"schemaVersion\": 4", resaved);
        var again = Loaded(resaved, out _);
        Assert.Equal(TowerHash.Of(game.State), TowerHash.Of(again.State));
    }

    [Fact]
    public void A_version_1_save_with_an_edited_field_still_fails_its_hash()
    {
        var (b, r) = TestData.Load();
        string edited = Fixture("save_v1.json").Replace("\"coins\": 9933", "\"coins\": 9934");

        var result = SaveReader.Read(edited, b, r);

        Assert.False(result.Accepted);
        Assert.Equal(SaveFormat.Reasons.HashMismatch, result.Reason);
    }

    [Fact]
    public void Version_4_saves_keep_edited_hive_weights()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(20260512, b, r);
        sim.PlaceFloor("home");
        sim.State.Hive.AdjustOutput(b.Hive!.HiddenSize, -7);
        sim.State.Hive.AdjustOutput(HiveChoice.Shop, 0, 3);
        sim.State.Hive.AdjustOutput(HiveChoice.Job, 0, -3);

        var loaded = Loaded(SaveFormat.Write(sim), out _);

        Assert.Equal(sim.State.Hive.OutputWeights, loaded.State.Hive.OutputWeights);
        Assert.Equal(sim.State.Hive.ShopWeights, loaded.State.Hive.ShopWeights);
        Assert.Equal(sim.State.Hive.JobWeights, loaded.State.Hive.JobWeights);
        Assert.Equal(sim.State.Hive.HiddenWeights, loaded.State.Hive.HiddenWeights);
    }

    [Fact]
    public void A_version_3_save_loads_with_zero_choice_heads()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(20260512, b, r);
        sim.PlaceFloor("home");
        var root = JsonNode.Parse(SaveFormat.Write(sim))!.AsObject();
        root["schemaVersion"] = 3;
        var hive = (JsonObject)root["hive"]!;
        hive.Remove("shopWeights");
        hive.Remove("jobWeights");
        root["stateHash"] = TowerHash.OfV3(sim.State);

        var loaded = Loaded(root.ToJsonString(), out _);

        Assert.All(loaded.State.Hive.ShopWeights, weight => Assert.Equal(0, weight));
        Assert.All(loaded.State.Hive.JobWeights, weight => Assert.Equal(0, weight));
        Assert.Equal(TowerHash.OfV3(sim.State), TowerHash.OfV3(loaded.State));
    }

    [Fact]
    public void Changing_a_hive_weight_changes_the_hash()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(20260512, b, r);
        string before = TowerHash.Of(sim.State);

        sim.State.Hive.AdjustHidden(0, 0, 1);

        Assert.NotEqual(before, TowerHash.Of(sim.State));
    }

    [Fact]
    public void Changing_a_choice_weight_changes_the_hash()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(20260512, b, r);
        string before = TowerHash.Of(sim.State);

        sim.State.Hive.AdjustOutput(HiveChoice.Shop, 0, 1);

        Assert.NotEqual(before, TowerHash.Of(sim.State));
    }

    [Fact]
    public void A_version_4_save_with_a_wrong_weight_count_is_rejected()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(20260512, b, r);
        string json = SaveFormat.Write(sim);
        string edited = json.Replace("\"shopWeights\": [", "\"shopWeights\": [\n      0,");

        var result = SaveReader.Read(edited, b, r);

        Assert.False(result.Accepted);
        Assert.Equal(SaveFormat.Reasons.Invalid, result.Reason);
        Assert.Contains("'shopWeights'", result.Detail);
    }
}
