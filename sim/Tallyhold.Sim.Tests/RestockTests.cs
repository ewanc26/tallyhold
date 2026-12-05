using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Simulation;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The restock command: cost from balance, rejection when poor or on the wrong floor, and its hash effect.</summary>
public class RestockTests
{
    private static CoreSim SimWithCoins(long coins, ShopSpec? cafe = null)
    {
        var (b, r) = TestData.Load();
        var shops = new Dictionary<string, ShopSpec>(StringComparer.Ordinal) { ["cafe"] = cafe ?? b.Shops["cafe"] };
        return new CoreSim(1, b with { StartingCoins = coins, Shops = shops }, r);
    }

    [Fact]
    public void Restocking_pays_the_restock_cost_and_adds_the_restock_amount()
    {
        var (b, _) = TestData.Load();
        var sim = SimWithCoins(1_000, b.Shops["cafe"] with { StartingStock = 0 });
        sim.PlaceFloor("cafe");
        long before = sim.State.Wallet.Coins;

        var result = sim.RestockShop(1);

        Assert.True(result.Accepted);
        Assert.Equal(before - b.RestockCost, sim.State.Wallet.Coins);
        Assert.Equal(b.Shops["cafe"].RestockAmount, sim.State.Floors[0].Shop!.Stock.Raw);
    }

    [Fact]
    public void Restocking_is_rejected_when_the_player_cannot_pay()
    {
        var sim = SimWithCoins(40);
        sim.PlaceFloor("cafe");
        int stockBefore = sim.State.Floors[0].Shop!.Stock.Raw;

        var result = sim.RestockShop(1);

        Assert.False(result.Accepted);
        Assert.Equal(ReasonCodes.InsufficientCoins, result.Reason);
        Assert.Equal(stockBefore, sim.State.Floors[0].Shop!.Stock.Raw);
        Assert.DoesNotContain(sim.State.PendingEvents, e => e.Type == "floor_restocked");
    }

    [Fact]
    public void Restocking_rejects_unknown_floors_and_floors_that_are_not_shops()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(1, b with { StartingCoins = 1_000 }, r);
        sim.PlaceFloor("home");

        Assert.Equal(ReasonCodes.UnknownFloor, sim.RestockShop(99).Reason);
        Assert.Equal(ReasonCodes.NotAShop, sim.RestockShop(1).Reason);
    }

    [Fact]
    public void A_successful_restock_raises_floor_restocked()
    {
        var sim = SimWithCoins(1_000);
        sim.PlaceFloor("cafe");

        sim.RestockShop(1);

        Assert.Contains(sim.State.PendingEvents, e => e.Type == "floor_restocked");
    }

    [Fact]
    public void The_state_hash_changes_when_a_shop_is_restocked()
    {
        var (b, _) = TestData.Load();
        var sim = SimWithCoins(1_000, b.Shops["cafe"] with { StartingStock = 0 });
        sim.PlaceFloor("cafe");
        string before = sim.Snapshot().StateHash;

        sim.RestockShop(1);

        Assert.NotEqual(before, sim.Snapshot().StateHash);
    }
}
