using Tallyhold.Sim.Core.Residents;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The demand readout: open jobs, unemployed residents and free rooms, counted from the state.</summary>
public class DemandTests
{
    private static CoreSim Sim()
    {
        var (b, r) = TestData.Load();
        return new CoreSim(1, b with { ArrivalChancePercent = 0, StartingCoins = 10_000 }, r);
    }

    [Fact]
    public void A_new_tower_has_no_jobs_residents_or_rooms_in_use()
    {
        var sim = Sim();
        sim.PlaceFloor("home");

        var snap = sim.Snapshot();

        Assert.Equal(0, snap.OpenJobs);
        Assert.Equal(0, snap.Unemployed);
        Assert.Equal(2, snap.FreeRooms);
    }

    [Fact]
    public void Open_jobs_fall_as_offices_are_staffed_and_unemployed_residents_fall_with_them()
    {
        var sim = Sim();
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        int jobsBefore = sim.Snapshot().OpenJobs;

        Assert.True(sim.StaffOffice().Accepted);
        var snap = sim.Snapshot();

        Assert.Equal(2, jobsBefore);
        Assert.Equal(1, snap.OpenJobs);
        Assert.Equal(1, snap.Unemployed);
        Assert.Equal(0, snap.FreeRooms);
    }
}
