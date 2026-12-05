using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Rules;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The shop and office events raised by commands, and the shipped example rules they trigger.</summary>
public class ShopOfficeRuleTests
{
    private static CoreSim Sim(Balance? balance = null)
    {
        var (b, r) = TestData.Load();
        return new CoreSim(1, balance ?? (b with { StartingCoins = 1_000, ArrivalChancePercent = 0 }), r);
    }

    [Fact]
    public void Opening_a_shop_fires_the_shop_opened_rule_on_the_next_day()
    {
        var sim = Sim();
        sim.PlaceFloor("cafe");

        var report = sim.EndDay();

        Assert.Contains(report.RuleFirings, f => f.Contains("shop_opened_footfall"));
    }

    [Fact]
    public void Restocking_fires_the_floor_restocked_rule_while_no_shop_is_out_of_stock()
    {
        var sim = Sim();
        sim.PlaceFloor("cafe");
        sim.RestockShop(1);

        var report = sim.EndDay();

        Assert.Contains(report.RuleFirings, f => f.Contains("restock_demand_lift"));
    }

    [Fact]
    public void Staffing_an_office_fires_the_office_staffed_rule()
    {
        var sim = Sim();
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        sim.StaffOffice(2);

        var report = sim.EndDay();

        Assert.Contains(report.RuleFirings, f => f.Contains("office_staffed_morale"));
    }

    [Fact]
    public void The_new_triggers_values_and_targets_are_all_known_to_the_parser()
    {
        Assert.Contains("shop_opened", RuleParser.Triggers);
        Assert.Contains("floor_restocked", RuleParser.Triggers);
        Assert.Contains("office_staffed", RuleParser.Triggers);
        Assert.Contains("shops.out_of_stock", RuleParser.Values);
        Assert.Contains("jobs.filled", RuleParser.Values);
        Assert.Contains("shops.demand", RuleParser.Targets);
    }
}
