using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Residents;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The hive chooses departures only among residents the rule has made eligible (brief 6.9).</summary>
public class HiveDepartureTests
{
    private static CoreSim NewGame(out HiveSpec spec)
    {
        var (b, r) = TestData.Load();
        spec = b.Hive!;
        var sim = new CoreSim(20260512, b, r);
        sim.PlaceFloor("home");
        return sim;
    }

    private static Resident AddResident(CoreSim sim, int satisfaction)
    {
        var resident = new Resident(sim.State.NextResidentId++, sim.State.Floors[0].Id, satisfaction);
        sim.State.Residents.Add(resident);
        return resident;
    }

    [Fact]
    public void A_resident_at_or_above_the_rule_threshold_stays_whatever_the_hive_says()
    {
        var sim = NewGame(out _);
        var resident = AddResident(sim, 60);

        sim.EndDay();

        Assert.Contains(resident, sim.State.Residents);
    }

    [Fact]
    public void An_eligible_resident_leaves_under_the_neutral_hive()
    {
        var sim = NewGame(out _);
        var resident = AddResident(sim, 10);

        sim.EndDay();

        Assert.DoesNotContain(resident, sim.State.Residents);
    }

    [Fact]
    public void An_eligible_resident_stays_when_the_hive_scores_it_below_the_threshold()
    {
        var sim = NewGame(out var spec);
        sim.State.Hive = new HiveNetwork(spec,
            new int[spec.HiddenSize * HiveNetwork.InputCount],
            new int[spec.HiddenSize + 1]);
        var resident = AddResident(sim, 10);

        sim.EndDay();

        Assert.Contains(resident, sim.State.Residents);
    }
}
