using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Simulation;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The park amenity floor, placed from data like any other floor.</summary>
public class ParkTests
{
    private static CoreSim IsolatedSim()
    {
        var (b, r) = TestData.Load();
        return new CoreSim(1, b with { RentPerResident = 0, ArrivalChancePercent = 0, StartingCoins = 1_000 }, r);
    }

    [Fact]
    public void A_park_is_placed_from_data_and_appears_in_the_snapshot_with_no_capacity()
    {
        var sim = IsolatedSim();
        var (b, _) = TestData.Load();
        var cost = b.Floors["park"].Cost;
        var before = sim.State.Wallet.Coins;

        var result = sim.PlaceFloor("park");

        Assert.True(result.Accepted);
        Assert.Equal(before - cost, sim.State.Wallet.Coins);
        var floor = Assert.Single(sim.Snapshot().Floors);
        Assert.Equal("park", floor.Kind);
        Assert.Equal(0, floor.Capacity);
    }
}
