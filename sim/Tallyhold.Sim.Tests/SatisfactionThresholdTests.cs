using Tallyhold.Sim.Core.Residents;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The rent threshold: a resident pays rent only while content enough, so a dear rent can starve a tower.</summary>
public class SatisfactionThresholdTests
{
    private static CoreSim Sim(int satisfaction, int residents, int rentLevel)
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(1, b with
        {
            ArrivalChancePercent = 0,
            StartingCoins = 1_000_000,
            RentPerResident = 5,
            StartingRentLevel = rentLevel,
        }, r);
        for (int i = 0; i < residents; i++) sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, satisfaction));
        return sim;
    }

    [Fact]
    public void A_resident_at_the_rent_threshold_pays_rent()
    {
        var (b, _) = TestData.Load();
        var sim = Sim(satisfaction: b.RentSatisfactionThreshold, residents: 3, rentLevel: 1);
        long before = sim.State.Wallet.Coins;
        long upkeep = sim.Snapshot().UpkeepPerDay;

        sim.EndDay();

        // Three residents at the base rent of 5 each, less the day's upkeep.
        Assert.Equal(before + 3 * 5 - upkeep, sim.State.Wallet.Coins);
    }

    [Fact]
    public void A_resident_below_the_rent_threshold_pays_no_rent()
    {
        // Satisfaction shows on a base-ten scale, so 30 is well clear of the threshold of 40 in both raw and shown value.
        var (b, _) = TestData.Load();
        var sim = Sim(satisfaction: b.RentSatisfactionThreshold - 10, residents: 3, rentLevel: 3);
        long before = sim.State.Wallet.Coins;
        long upkeep = sim.Snapshot().UpkeepPerDay;

        sim.EndDay();

        // Rent is collected before the day's satisfaction change, so no rent comes in and only upkeep is paid.
        Assert.Equal(before - upkeep, sim.State.Wallet.Coins);
    }

    [Fact]
    public void The_day_report_counts_the_residents_who_paid_no_rent()
    {
        var (b, _) = TestData.Load();
        var sim = Sim(satisfaction: b.RentSatisfactionThreshold - 10, residents: 2, rentLevel: 1);
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, b.RentSatisfactionThreshold));

        var report = sim.EndDay();

        // Two residents are under the threshold, and the third at the threshold pays.
        Assert.Equal(2, report.ResidentsWithoutRent);
    }

    [Fact]
    public void A_full_tower_at_the_default_rent_keeps_every_resident_above_the_leave_threshold()
    {
        // A tower at the shaft's full 120 residents, with the elevator at its maximum, for a month of days.
        var (b, _) = TestData.Load();
        var sim = Sim(satisfaction: 50, residents: 0, rentLevel: 1);
        for (int i = 0; i < 120; i++) sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        for (int i = 0; i < 20; i++)
        {
            sim.UpgradeElevator();
            sim.UpgradeElevatorCapacity();
            sim.AddElevatorCar();
        }
        Assert.Equal(120, sim.State.Elevator.DailyCapacity);

        for (int day = 0; day < 30; day++) sim.EndDay();

        Assert.Equal(120, sim.State.Residents.Count);
        Assert.All(sim.State.Residents, r => Assert.True(r.Satisfaction.Value >= b.LeaveSatisfactionThreshold,
            $"resident {r.Id} fell to {r.Satisfaction.Value}"));
    }
}
