using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Quantise;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Rules;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The typed debug save editor: valid patches, validation, unsafe writes and the edited tag.</summary>
public class SaveEditorTests
{
    private static (Balance Balance, RuleEngine Rules) Data() => TestData.Load();

    private static string Save(Balance balance, RuleEngine rules)
    {
        var sim = new CoreSim(7, balance with { StartingCoins = 1_000 }, rules);
        sim.PlaceFloor("home");
        sim.PlaceFloor("cafe");
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        return SaveFormat.Write(sim);
    }

    private static CoreSim Load(string json, Balance balance, RuleEngine rules)
    {
        var result = SaveReader.Read(json, balance, rules);
        Assert.True(result.Accepted, result.Reason + ": " + result.Detail);
        return result.Game!;
    }

    [Fact]
    public void Scalar_edits_are_validated_and_written_with_a_fresh_hash()
    {
        var (b, r) = Data();
        var edit = SaveEditor.Apply(Save(b, r),
            "{\"schemaVersion\":1,\"coins\":4321,\"day\":9,\"elevatorSpeed\":4}", b, r, validate: true);

        Assert.True(edit.Accepted, edit.Detail);
        var loaded = Load(edit.Json!, b, r);
        Assert.Equal(4321, loaded.State.Wallet.Coins);
        Assert.Equal(9, loaded.State.Day);
        Assert.Equal(4, loaded.State.Elevator.Speed);
        Assert.True(loaded.State.Edited);
        Assert.Contains("\"edited\": true", edit.Json!);
    }

    [Fact]
    public void Resident_and_shop_edits_use_the_zero_to_one_hundred_scale()
    {
        var (b, r) = Data();
        var edit = SaveEditor.Apply(Save(b, r),
            "{\"schemaVersion\":1,\"residents\":[{\"id\":1,\"satisfaction\":77}]," +
            "\"floors\":[{\"id\":2,\"stock\":33,\"demand\":66}]}", b, r, validate: true);

        Assert.True(edit.Accepted, edit.Detail);
        var loaded = Load(edit.Json!, b, r);
        Assert.Equal(77, loaded.State.Residents[0].Satisfaction.Raw);
        Assert.Equal(Scale.Quantise(77), loaded.State.Residents[0].Satisfaction.Value);
        var shop = loaded.State.Floors.First(f => f.IsShop);
        Assert.Equal(33, shop.Shop!.Stock.Raw);
        Assert.Equal(66, shop.Shop.Demand.Raw);
    }

    [Fact]
    public void A_job_can_be_set_and_cleared()
    {
        var (b, r) = Data();
        string save = Save(b, r);
        var office = new CoreSim(7, b with { StartingCoins = 1_000 }, r);
        office.PlaceFloor("home");
        office.PlaceFloor("office");
        office.State.Residents.Add(new Resident(office.State.NextResidentId++, 1, 50));
        string withOffice = SaveFormat.Write(office);

        var cleared = SaveEditor.Apply(save,
            "{\"schemaVersion\":1,\"residents\":[{\"id\":1,\"job\":null}]}", b, r, validate: true);
        Assert.True(cleared.Accepted, cleared.Detail);
        Assert.Null(Load(cleared.Json!, b, r).State.Residents[0].JobFloorId);

        var assigned = SaveEditor.Apply(withOffice,
            "{\"schemaVersion\":1,\"residents\":[{\"id\":1,\"job\":2}]}", b, r, validate: true);
        Assert.True(assigned.Accepted, assigned.Detail);
        Assert.Equal(2, Load(assigned.Json!, b, r).State.Residents[0].JobFloorId);
    }

    [Theory]
    [InlineData("{\"schemaVersion\":1,\"residents\":[{\"id\":1,\"satisfaction\":101}]}", "satisfaction")]
    [InlineData("{\"schemaVersion\":1,\"residents\":[{\"id\":99,\"satisfaction\":50}]}", "does not exist")]
    [InlineData("{\"schemaVersion\":1,\"floors\":[{\"id\":1,\"stock\":10}]}", "not a shop")]
    [InlineData("{\"schemaVersion\":1,\"coins\":1.5}", "coins")]
    [InlineData("{\"schemaVersion\":1,\"unknown\":1}", "unknown")]
    [InlineData("{\"schemaVersion\":2,\"coins\":1}", "schemaVersion")]
    public void A_bad_patch_is_rejected_with_its_field(string patch, string named)
    {
        var (b, r) = Data();

        var result = SaveEditor.Apply(Save(b, r), patch, b, r, validate: true);

        Assert.False(result.Accepted);
        Assert.Equal(SaveFormat.Reasons.Invalid, result.Reason);
        Assert.Contains(named, result.Detail);
    }

    [Fact]
    public void The_shop_and_job_heads_can_be_edited()
    {
        var (b, r) = Data();
        var edit = SaveEditor.Apply(Save(b, r),
            "{\"schemaVersion\":1,\"hive\":{\"shopWeights\":[1,2,3,4,5]," +
            "\"jobWeights\":[6,7,8,9,10]}}", b, r, validate: true);

        Assert.True(edit.Accepted, edit.Detail);
        var loaded = Load(edit.Json!, b, r);
        Assert.Equal(new[] { 1, 2, 3, 4, 5 }, loaded.State.Hive.ShopWeights);
        Assert.Equal(new[] { 6, 7, 8, 9, 10 }, loaded.State.Hive.JobWeights);
    }

    [Fact]
    public void An_unsafe_edit_skips_the_state_checks_and_is_not_loadable()
    {
        var (b, r) = Data();
        string save = Save(b, r);

        var edit = SaveEditor.Apply(save, "{\"schemaVersion\":1,\"coins\":5}", b, r, validate: false);

        Assert.True(edit.Accepted);
        Assert.True(edit.Unsafe);
        Assert.Equal(SaveFormat.Reasons.HashMismatch, SaveReader.Read(edit.Json!, b, r).Reason);
        Assert.Contains("\"coins\":5", edit.Json!);
        Assert.Contains("\"edited\":true", edit.Json!);
    }

    [Fact]
    public void An_unsafe_edit_skips_range_checks_for_broken_states()
    {
        var (b, r) = Data();

        var edit = SaveEditor.Apply(Save(b, r),
            "{\"schemaVersion\":1,\"elevatorSpeed\":0,\"residents\":[{\"id\":1,\"satisfaction\":150}]}",
            b, r, validate: false);

        Assert.True(edit.Accepted);
        Assert.Equal(SaveFormat.Reasons.Invalid, SaveReader.Read(edit.Json!, b, r).Reason);
    }

    [Fact]
    public void An_unsafe_write_is_logged()
    {
        string path = Path.Combine(Path.GetTempPath(), "tallyhold-unsafe-" + Guid.NewGuid().ToString("N") + ".log");
        try
        {
            Assert.True(SaveEditor.LogUnsafe(path, "coins=5"));
            Assert.Contains("coins=5", File.ReadAllText(path));
        }
        finally
        {
            File.Delete(path);
        }
    }
}
