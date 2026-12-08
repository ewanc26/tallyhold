using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Simulation;
using Tallyhold.Sim.Core.Tower;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Elevator capacity and cars: what they cost, what they carry, and what the commute and upkeep do with them.</summary>
public class ElevatorCapacityTests
{
    /// <summary>The congestion rule's penalty, as data/rules/congestion_penalty.json sets it.</summary>
    private const int CongestionPenalty = 10;

    private static CoreSim Sim(long coins = 10_000)
    {
        var (b, r) = TestData.Load();
        return new CoreSim(1, b with { ArrivalChancePercent = 0, StartingCoins = coins, RentPerResident = 0 }, r);
    }

    private static void AddResidents(CoreSim sim, int count)
    {
        for (int i = 0; i < count; i++)
            sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
    }

    [Fact]
    public void A_new_shaft_carries_one_resident_per_trip_on_one_car()
    {
        var (b, _) = TestData.Load();
        var snap = Sim().Snapshot();

        Assert.Equal(b.StartingElevatorCapacity, snap.ElevatorCapacity);
        Assert.Equal(b.StartingElevatorCars, snap.ElevatorCars);
        Assert.Equal(b.StartingElevatorSpeed * b.StartingElevatorCars * b.StartingElevatorCapacity, snap.DailyCapacity);
    }

    [Fact]
    public void Capacity_upgrades_cost_coins_and_stop_at_the_maximum()
    {
        var (b, _) = TestData.Load();
        var sim = Sim(coins: b.ElevatorCapacityUpgradeCost * 100);
        long before = sim.State.Wallet.Coins;

        int upgrades = b.MaxElevatorCapacity - b.StartingElevatorCapacity;
        var results = Enumerable.Range(0, upgrades).Select(_ => sim.UpgradeElevatorCapacity()).ToList();
        var atMax = sim.UpgradeElevatorCapacity();

        Assert.All(results, r => Assert.True(r.Accepted));
        Assert.Equal(b.MaxElevatorCapacity, sim.Snapshot().ElevatorCapacity);
        Assert.Equal(ReasonCodes.ElevatorAtMaxCapacity, atMax.Reason);
        Assert.Equal(before - b.ElevatorCapacityUpgradeCost * (b.MaxElevatorCapacity - b.StartingElevatorCapacity),
            sim.State.Wallet.Coins);
    }

    [Fact]
    public void A_car_costs_coins_and_adds_trips_and_capacity_until_the_maximum()
    {
        var (b, _) = TestData.Load();
        var sim = Sim(coins: b.ElevatorCarCost * 100);
        int tripsBefore = sim.State.Elevator.TripsPerDay;

        Assert.True(sim.AddElevatorCar().Accepted);
        Assert.Equal(tripsBefore * 2, sim.State.Elevator.TripsPerDay);
        for (int i = 1; i < b.MaxElevatorCars - b.StartingElevatorCars; i++) sim.AddElevatorCar();

        Assert.Equal(ReasonCodes.ElevatorAtMaxCars, sim.AddElevatorCar().Reason);
    }

    [Fact]
    public void A_purchase_the_purse_cannot_cover_is_rejected_and_changes_nothing()
    {
        var sim = Sim(coins: 0);

        Assert.Equal(ReasonCodes.InsufficientCoins, sim.UpgradeElevatorCapacity().Reason);
        Assert.Equal(ReasonCodes.InsufficientCoins, sim.AddElevatorCar().Reason);
        Assert.Equal(1, sim.State.Elevator.Capacity);
        Assert.Equal(1, sim.State.Elevator.Cars);
    }

    [Fact]
    public void Capacity_that_carries_every_resident_earns_the_commute_gain_and_less_capacity_loses_it()
    {
        var (b, _) = TestData.Load();
        // Ten residents: a shaft of speed 10 with one car carries 10 a day at capacity 1 (met), so a second run with
        // eleven residents (not met) is the contrast. Both towers start identical.
        var met = Sim();
        var crowded = Sim();
        foreach (var sim in new[] { met, crowded })
        {
            sim.PlaceFloor("home");
            while (sim.State.Elevator.CanUpgrade) sim.State.Elevator.Upgrade();
        }
        AddResidents(met, 10);
        AddResidents(crowded, 11);

        met.EndDay();
        crowded.EndDay();

        Assert.Equal(b.CommuteGain, met.State.Residents[0].Satisfaction.Raw - 50);
        // Over capacity the commute loss applies, and so does the congestion penalty (data/rules/congestion_penalty.json).
        Assert.Equal(-(b.CommuteLoss + CongestionPenalty), crowded.State.Residents[0].Satisfaction.Raw - 50);
    }

    [Fact]
    public void A_second_car_lets_a_larger_tower_earn_the_commute_gain()
    {
        var (b, _) = TestData.Load();
        var one = Sim();
        var two = Sim(coins: b.ElevatorCarCost * 10);
        foreach (var sim in new[] { one, two })
        {
            sim.PlaceFloor("home");
            while (sim.State.Elevator.CanUpgrade) sim.State.Elevator.Upgrade();
            AddResidents(sim, 11);
        }
        Assert.True(two.AddElevatorCar().Accepted);

        one.EndDay();
        two.EndDay();

        Assert.Equal(-(b.CommuteLoss + CongestionPenalty), one.State.Residents[0].Satisfaction.Raw - 50);
        Assert.Equal(b.CommuteGain, two.State.Residents[0].Satisfaction.Raw - 50);
    }

    [Fact]
    public void Each_car_costs_its_speed_tier_in_upkeep()
    {
        var (b, _) = TestData.Load();
        var sim = Sim(coins: b.ElevatorCarCost * 10);
        long one = Upkeep.PerDay(sim.State, b);

        sim.AddElevatorCar();

        Assert.Equal(one + sim.State.Elevator.Speed * b.ElevatorRunningCostPerSpeed, Upkeep.PerDay(sim.State, b));
    }

    [Fact]
    public void Capacity_and_cars_survive_a_save_and_resave_to_the_same_bytes()
    {
        var (b, r) = TestData.Load();
        var sim = Sim(coins: 10_000);
        sim.UpgradeElevatorCapacity();
        sim.AddElevatorCar();
        string json = SaveFormat.Write(sim);

        var loaded = SaveReader.Read(json, b, r);

        Assert.True(loaded.Accepted, loaded.Detail);
        Assert.Equal(2, loaded.Game!.State.Elevator.Capacity);
        Assert.Equal(2, loaded.Game.State.Elevator.Cars);
        Assert.Equal(json, SaveFormat.Write(loaded.Game));
    }

    [Fact]
    public void A_version_5_save_loads_at_the_starting_capacity_and_cars_and_checks_its_own_hash()
    {
        var (b, r) = TestData.Load();
        var sim = Sim();
        string v6 = SaveFormat.Write(sim);
        string v5 = RentLevelTests.WithoutElevatorFields(v6)
            .Replace("\"schemaVersion\": 6", "\"schemaVersion\": 5")
            .Replace(TowerHash.Of(sim.State), TowerHash.OfV5(sim.State));

        var loaded = SaveReader.Read(v5, b, r);

        Assert.True(loaded.Accepted, loaded.Detail);
        Assert.Equal(b.StartingElevatorCapacity, loaded.Game!.State.Elevator.Capacity);
        Assert.Equal(b.StartingElevatorCars, loaded.Game.State.Elevator.Cars);
    }
}
