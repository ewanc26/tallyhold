using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Simulation;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Each resident's job floor in the snapshot: the office they work at, or null while unemployed.</summary>
public class ResidentJobFloorTests
{
    private static CoreSim IsolatedSim()
    {
        var (b, r) = TestData.Load();
        return new CoreSim(1, b with { RentPerResident = 0, ArrivalChancePercent = 0, StartingCoins = 1_000 }, r);
    }

    [Fact]
    public void Snapshot_names_each_residents_job_floor_and_null_while_unemployed()
    {
        var sim = IsolatedSim();
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        sim.StaffOffice(2);

        var residents = sim.Snapshot().Residents;

        Assert.Equal(2, residents[0].JobFloorId);
        Assert.Null(residents[1].JobFloorId);
    }
}
