using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Rules;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Shop floors: placement, stock and demand, and income only while stocked.</summary>
public class ShopTests
{
    /// <summary>Rent and arrivals are switched off, so a shop's coins are the only income that moves.</summary>
    private static CoreSim IsolatedSim(ShopSpec? cafe = null)
    {
        var (b, r) = TestData.Load();
        var shops = new Dictionary<string, ShopSpec>(StringComparer.Ordinal) { ["cafe"] = cafe ?? b.Shops["cafe"] };
        var quiet = b with { RentPerResident = 0, ArrivalChancePercent = 0, StartingCoins = 1_000, Shops = shops };
        return new CoreSim(1, quiet, r);
    }

    private static void AddResident(CoreSim sim, int homeFloorId) =>
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, homeFloorId, 50));

    private static Floor Shop(CoreSim sim) => sim.State.Floors.Single(f => f.IsShop);

    [Fact]
    public void Opening_a_shop_spends_its_cost_and_starts_with_stock_and_demand()
    {
        var sim = IsolatedSim();

        Assert.True(sim.PlaceFloor("cafe").Accepted);

        Assert.Equal(1_000 - 40, sim.State.Wallet.Coins);
        Assert.Equal(60, Shop(sim).Shop!.Stock.Value);
        Assert.Equal(20, Shop(sim).Shop!.Demand.Value);
    }

    [Fact]
    public void A_stocked_shop_earns_income_and_sells_from_its_stock()
    {
        var sim = IsolatedSim();
        sim.PlaceFloor("home");
        sim.PlaceFloor("cafe");
        AddResident(sim, 1);
        long coinsBefore = sim.State.Wallet.Coins;
        // Read the raw accumulator: a sale of two units from 60 still reads 60 after quantising.
        int stockBefore = Shop(sim).Shop!.Stock.Raw;

        var report = sim.EndDay();

        Assert.True(report.Income > 0);
        Assert.Equal(coinsBefore + report.Income - report.Expenses, sim.State.Wallet.Coins);
        Assert.True(Shop(sim).Shop!.Stock.Raw < stockBefore);
    }

    [Fact]
    public void An_empty_shop_earns_no_income_and_residents_nearby_lose_satisfaction()
    {
        var (b, _) = TestData.Load();
        var stocked = IsolatedSim();
        var empty = IsolatedSim(b.Shops["cafe"] with { StartingStock = 0 });
        foreach (var sim in new[] { stocked, empty })
        {
            sim.PlaceFloor("home");
            sim.PlaceFloor("cafe");
            AddResident(sim, 1);
        }
        long emptyCoinsBefore = empty.State.Wallet.Coins;

        var emptyReport = empty.EndDay();
        stocked.EndDay();

        Assert.Equal(0, emptyReport.Income);
        // An empty shop earns nothing, so the only change to its coins is the day's upkeep.
        Assert.Equal(emptyCoinsBefore - emptyReport.Expenses, empty.State.Wallet.Coins);
        Assert.True(empty.State.Residents[0].Satisfaction.Value < stocked.State.Residents[0].Satisfaction.Value);
    }

    [Fact]
    public void Demand_rises_with_a_nearby_resident_and_falls_once_the_shop_is_out_of_stock()
    {
        var (b, _) = TestData.Load();
        var stocked = IsolatedSim();
        var empty = IsolatedSim(b.Shops["cafe"] with { StartingStock = 0 });
        foreach (var sim in new[] { stocked, empty })
        {
            sim.PlaceFloor("home");
            sim.PlaceFloor("cafe");
            AddResident(sim, 1);
        }
        int startDemand = Shop(stocked).Shop!.Demand.Raw;

        stocked.EndDay();
        empty.EndDay();

        Assert.True(Shop(stocked).Shop!.Demand.Raw > startDemand);
        Assert.True(Shop(empty).Shop!.Demand.Raw < startDemand);
    }
}
