using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Simulation;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Office floors: staffing from the unemployed, rejection rules, office income and job satisfaction.</summary>
public class OfficeTests
{
    /// <summary>Rent and arrivals are off, so an office's coins are the only income that moves.</summary>
    private static CoreSim IsolatedSim()
    {
        var (b, r) = TestData.Load();
        return new CoreSim(1, b with { RentPerResident = 0, ArrivalChancePercent = 0, StartingCoins = 1_000 }, r);
    }

    private static void AddResident(CoreSim sim, int homeFloorId) =>
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, homeFloorId, 50));

    [Fact]
    public void Staffing_gives_an_unemployed_resident_a_post_and_raises_office_staffed()
    {
        var sim = IsolatedSim();
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        AddResident(sim, 1);

        var result = sim.StaffOffice(2);

        Assert.True(result.Accepted);
        Assert.Equal(2, sim.State.Residents[0].JobFloorId);
        Assert.Contains(sim.State.PendingEvents, e => e.Type == "office_staffed");
    }

    [Fact]
    public void Staffing_is_rejected_for_unknown_floors_and_floors_that_are_not_offices()
    {
        var sim = IsolatedSim();
        sim.PlaceFloor("home");
        AddResident(sim, 1);

        Assert.Equal(ReasonCodes.UnknownFloor, sim.StaffOffice(99).Reason);
        Assert.Equal(ReasonCodes.NotAnOffice, sim.StaffOffice(1).Reason);
    }

    [Fact]
    public void Staffing_is_rejected_when_there_is_nobody_unemployed()
    {
        var sim = IsolatedSim();
        sim.PlaceFloor("office");

        Assert.Equal(ReasonCodes.NoUnemployedResidents, sim.StaffOffice(1).Reason);
    }

    [Fact]
    public void Staffing_stops_at_the_office_job_count()
    {
        var (b, _) = TestData.Load();
        var sim = IsolatedSim();
        sim.PlaceFloor("office");
        for (int i = 0; i < b.Floors["office"].Jobs + 1; i++) AddResident(sim, 1);

        for (int i = 0; i < b.Floors["office"].Jobs; i++) Assert.True(sim.StaffOffice(1).Accepted);

        Assert.Equal(ReasonCodes.NoOpenJobs, sim.StaffOffice(1).Reason);
    }

    [Fact]
    public void A_staffed_office_earns_income_for_each_filled_job_and_an_empty_one_earns_nothing()
    {
        var (b, _) = TestData.Load();
        var sim = IsolatedSim();
        sim.PlaceFloor("office");
        Assert.Equal(0, sim.EndDay().Income);

        AddResident(sim, 1);
        AddResident(sim, 1);
        sim.StaffOffice(1);
        sim.StaffOffice(1);

        Assert.Equal(2 * b.OfficeIncomePerJob, sim.EndDay().Income);
    }

    [Fact]
    public void Employed_residents_gain_job_satisfaction_over_the_unemployed()
    {
        var (b, _) = TestData.Load();
        var sim = IsolatedSim();
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        AddResident(sim, 1);
        AddResident(sim, 1);
        sim.StaffOffice(2);

        sim.EndDay();

        var employed = sim.State.Residents[0];
        var unemployed = sim.State.Residents[1];
        Assert.Equal(b.JobSatisfactionGain, employed.Satisfaction.Raw - unemployed.Satisfaction.Raw);
    }

    [Fact]
    public void The_state_hash_changes_when_a_resident_is_staffed()
    {
        var sim = IsolatedSim();
        sim.PlaceFloor("office");
        AddResident(sim, 1);
        string before = sim.Snapshot().StateHash;

        sim.StaffOffice(1);

        Assert.NotEqual(before, sim.Snapshot().StateHash);
    }
}
