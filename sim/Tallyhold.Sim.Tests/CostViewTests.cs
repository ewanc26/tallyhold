using Tallyhold.Sim.Core.Simulation;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The snapshot carries what each purchase costs, read from the balance, so the front-end can show prices.</summary>
public class CostViewTests
{
    [Fact]
    public void Snapshot_reports_every_purchase_cost_from_the_balance()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(1, b, r);

        var costs = sim.Snapshot().Costs;

        Assert.Equal(b.ElevatorUpgradeCost, costs.ElevatorUpgrade);
        Assert.Equal(b.RestockCost, costs.Restock);
        foreach (var (kind, spec) in b.Floors)
            Assert.Equal(spec.Cost, costs.Floors[kind]);
        foreach (var (kind, spec) in b.Shops)
            Assert.Equal(spec.Cost, costs.Shops[kind]);
    }
}
