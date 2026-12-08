using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Rules;
using Tallyhold.Sim.Core.Simulation;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

public class SimulationTests
{
    private static CoreSim NewSim(ulong seed, Balance? balance = null, RuleEngine? rules = null)
    {
        var (b, r) = TestData.Load();
        return new CoreSim(seed, balance ?? b, rules ?? r);
    }

    [Fact]
    public void Placing_a_floor_spends_coins_and_is_rejected_when_poor()
    {
        var sim = NewSim(1);
        Assert.True(sim.PlaceFloor("home").Accepted);
        Assert.Equal(70, sim.State.Wallet.Coins);

        Assert.Equal(ReasonCodes.UnknownFloorKind, sim.PlaceFloor("casino").Reason);
        Assert.Equal(70, sim.State.Wallet.Coins);

        sim.PlaceFloor("home");
        sim.PlaceFloor("home");
        Assert.Equal(ReasonCodes.InsufficientCoins, sim.PlaceFloor("home").Reason);
    }

    [Fact]
    public void Upgrading_the_elevator_stops_at_max_speed()
    {
        var (b, r) = TestData.Load();
        var rich = b with { StartingCoins = 10_000, MaxElevatorSpeed = 4, StartingElevatorSpeed = 3 };
        var sim = NewSim(1, rich, r);

        Assert.True(sim.UpgradeElevator().Accepted);
        Assert.Equal(4, sim.State.Elevator.Speed);
        Assert.Equal(ReasonCodes.ElevatorAtMaxSpeed, sim.UpgradeElevator().Reason);
    }

    [Fact]
    public void A_resident_arrives_when_the_chance_is_certain()
    {
        var (b, r) = TestData.Load();
        var sure = b with { ArrivalChancePercent = 100 };
        var sim = NewSim(7, sure, r);
        sim.PlaceFloor("home");

        var report = sim.EndDay();

        Assert.Equal(1, report.Arrivals);
        Assert.Single(sim.State.Residents);
        Assert.Equal(1, sim.State.Day);
    }

    [Fact]
    public void Congestion_rule_fires_once_residents_outnumber_the_elevator()
    {
        // Arrivals stop at the shaft's daily capacity, so over-capacity residents can only come from a save edit.
        // This puts them there directly and checks the rule still fires.
        var (b, r) = TestData.Load();
        var setup = b with { ArrivalChancePercent = 0, StartingElevatorSpeed = 1, StartingCoins = 1_000 };
        var sim = NewSim(3, setup, r);
        sim.PlaceFloor("home");

        sim.State.Residents.Add(new Tallyhold.Sim.Core.Residents.Resident(sim.State.NextResidentId++, 1, 50));
        var day1 = sim.EndDay();
        Assert.DoesNotContain(day1.RuleFirings, f => f.Contains("congestion_penalty"));

        sim.State.Residents.Add(new Tallyhold.Sim.Core.Residents.Resident(sim.State.NextResidentId++, 1, 50));
        var day2 = sim.EndDay();
        Assert.Contains(day2.RuleFirings, f => f.Contains("congestion_penalty"));
    }

    [Fact]
    public void Arrivals_stop_once_the_shaft_carries_every_resident_it_can()
    {
        var (b, r) = TestData.Load();
        var sim = NewSim(5, b with { ArrivalChancePercent = 100, StartingElevatorSpeed = 1, StartingCoins = 100_000 }, r);
        for (int i = 0; i < 10; i++) sim.PlaceFloor("home");

        for (int day = 0; day < 30; day++) sim.EndDay();

        Assert.Equal(sim.State.Elevator.DailyCapacity, sim.State.Residents.Count);
    }

    [Fact]
    public void Day_report_lists_the_events_that_day_dispatched()
    {
        var sim = NewSim(1);
        sim.PlaceFloor("home");

        var report = sim.EndDay();

        Assert.Contains(report.Events, e => e.Type == "day_started");
        Assert.Contains(report.Events, e => e.Type == "floor_built");
        Assert.All(report.Events, e => Assert.Equal(0, e.Day));
    }

    [Fact]
    public void Upgrade_relief_rule_fires_on_the_day_after_an_upgrade()
    {
        var (b, r) = TestData.Load();
        var sim = NewSim(5, b with { StartingCoins = 1_000 }, r);
        sim.UpgradeElevator();

        var report = sim.EndDay();

        Assert.Contains(report.RuleFirings, f => f.Contains("upgrade_relief"));
    }

    [Fact]
    public void Same_seed_and_commands_give_the_same_hash_each_day()
    {
        var a = NewSim(42);
        var b = NewSim(42);
        var hashesA = new List<string>();
        var hashesB = new List<string>();

        for (int day = 0; day < 30; day++)
        {
            if (day == 0) { a.PlaceFloor("home"); b.PlaceFloor("home"); }
            if (day == 1) { a.PlaceFloor("cafe"); b.PlaceFloor("cafe"); }
            if (day == 2) { a.RestockShop(2); b.RestockShop(2); }
            if (day == 3) { a.PlaceFloor("office"); b.PlaceFloor("office"); }
            if (day == 4) { a.StaffOffice(3); b.StaffOffice(3); }
            if (day == 5) { a.UpgradeElevator(); b.UpgradeElevator(); }
            a.EndDay();
            b.EndDay();
            hashesA.Add(TowerHashOf(a));
            hashesB.Add(TowerHashOf(b));
        }

        Assert.Equal(hashesA, hashesB);
    }

    [Fact]
    public void A_different_seed_eventually_diverges()
    {
        var a = NewSim(42);
        var b = NewSim(43);
        a.PlaceFloor("home");
        b.PlaceFloor("home");

        for (int day = 0; day < 30; day++)
        {
            a.EndDay();
            b.EndDay();
        }

        Assert.NotEqual(TowerHashOf(a), TowerHashOf(b));
    }

    [Fact]
    public void Snapshot_reports_shop_and_office_flags()
    {
        var (b, rules) = TestData.Load();
        var sim = new CoreSim(1, b with { StartingCoins = 1_000, ArrivalChancePercent = 0 }, rules);
        sim.PlaceFloor("home");
        sim.PlaceFloor("cafe");
        sim.PlaceFloor("office");

        var snap = sim.Snapshot();

        Assert.False(snap.Floors[0].IsShop);
        Assert.False(snap.Floors[0].IsOffice);
        Assert.True(snap.Floors[1].IsShop);
        Assert.False(snap.Floors[1].IsOffice);
        Assert.False(snap.Floors[2].IsShop);
        Assert.True(snap.Floors[2].IsOffice);
    }

    private static string TowerHashOf(CoreSim sim) => sim.Snapshot().StateHash;
}
