using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Rules;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Simulation;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Upkeep: what the tower costs each day, how it is paid, and what happens when it cannot be.</summary>
public class UpkeepTests
{
    /// <summary>Rent, income and arrivals are off, so only upkeep moves the coins.</summary>
    private static CoreSim IsolatedSim(long coins = 1_000)
    {
        var (b, r) = TestData.Load();
        return new CoreSim(1, b with { RentPerResident = 0, ArrivalChancePercent = 0, StartingCoins = coins }, r);
    }

    [Fact]
    public void Upkeep_is_each_floor_plus_the_elevator_running_cost_for_its_speed()
    {
        var (b, _) = TestData.Load();
        var sim = IsolatedSim();
        sim.PlaceFloor("home");
        sim.PlaceFloor("park");

        long expected = b.Floors["home"].Upkeep + b.Floors["park"].Upkeep
            + sim.State.Elevator.Speed * b.ElevatorRunningCostPerSpeed;

        Assert.Equal(expected, Upkeep.PerDay(sim.State, b));
        Assert.Equal(expected, sim.Snapshot().UpkeepPerDay);
    }

    [Fact]
    public void A_shop_pays_its_own_upkeep_from_its_shop_type()
    {
        var (b0, _) = TestData.Load();
        // The cafe's upkeep is set in its shop file. Give it a different figure to show the shop's own value is used.
        var cafe = b0.Shops["cafe"] with { Upkeep = 7 };
        var b = b0 with { Shops = new Dictionary<string, ShopSpec>(b0.Shops, StringComparer.Ordinal) { ["cafe"] = cafe } };
        var sim = new CoreSim(1, b with { RentPerResident = 0, ArrivalChancePercent = 0, StartingCoins = 1_000 }, TestData.Load().Rules);
        sim.PlaceFloor("home");
        long withoutShop = Upkeep.PerDay(sim.State, b);
        sim.PlaceFloor("cafe");

        Assert.Equal(withoutShop + 7, Upkeep.PerDay(sim.State, b));
    }

    [Fact]
    public void Each_shop_type_pays_the_upkeep_in_its_own_file()
    {
        var (b, _) = TestData.Load();
        Assert.True(b.Shops["cafe"].Upkeep > 0);
    }

    [Fact]
    public void A_day_pays_its_upkeep_from_the_coins_and_reports_it()
    {
        var sim = IsolatedSim();
        sim.PlaceFloor("home");
        long before = sim.State.Wallet.Coins;
        long due = Upkeep.PerDay(sim.State, TestData.Load().Balance);

        var report = sim.EndDay();

        Assert.Equal(due, report.Expenses);
        Assert.Equal(0, report.Shortfall);
        Assert.Equal(before - due, sim.State.Wallet.Coins);
    }

    [Fact]
    public void Upkeep_that_cannot_be_paid_is_a_shortfall_and_costs_every_resident_satisfaction()
    {
        var (b, _) = TestData.Load();
        var broke = IsolatedSim(coins: 0);
        var flush = IsolatedSim(coins: 1_000);
        foreach (var sim in new[] { broke, flush })
        {
            sim.PlaceFloor("home");
            sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        }

        var brokeReport = broke.EndDay();
        var flushReport = flush.EndDay();

        Assert.Equal(0, broke.State.Wallet.Coins);
        Assert.Equal(brokeReport.Expenses, brokeReport.Shortfall);
        Assert.Equal(0, flushReport.Shortfall);
        // Both towers are identical apart from the unpaid day, so the gap in the hidden accumulator is exactly the
        // configured loss. The shown value is quantised (brief 6.1), so it can round the gap either way.
        int gap = flush.State.Residents[0].Satisfaction.Raw - broke.State.Residents[0].Satisfaction.Raw;
        Assert.Equal(b.UnpaidSatisfactionLoss, gap);
    }
}
