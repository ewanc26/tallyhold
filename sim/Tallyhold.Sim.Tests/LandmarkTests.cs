using System.Text.RegularExpressions;
using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Simulation;
using Tallyhold.Sim.Core.Tower;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Landmarks, the late-game coin sink: what each costs, how many a tower holds, and what they add to residents.</summary>
public class LandmarkTests
{
    private static CoreSim Sim(long coins = 1_000_000, int residents = 0)
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(1, b with { ArrivalChancePercent = 0, StartingCoins = coins, RentPerResident = 0 }, r);
        for (int i = 0; i < residents; i++) sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        return sim;
    }

    [Fact]
    public void Each_landmark_costs_one_more_base_price_than_the_last()
    {
        var (b, _) = TestData.Load();
        var sim = Sim();

        Assert.Equal(b.LandmarkBaseCost, sim.Snapshot().Costs.Landmark);
        long before = sim.State.Wallet.Coins;
        Assert.True(sim.BuildLandmark().Accepted);
        Assert.Equal(before - b.LandmarkBaseCost, sim.State.Wallet.Coins);
        Assert.Equal(2 * b.LandmarkBaseCost, sim.Snapshot().Costs.Landmark);
    }

    [Fact]
    public void The_price_rises_with_the_residents_the_tower_holds()
    {
        var (b, _) = TestData.Load();
        var sim = Sim();
        // Ten residents is one step, so the base price still holds; twenty residents is two steps.
        for (int i = 0; i < b.LandmarkResidentsPerStep; i++) sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        Assert.Equal(b.LandmarkBaseCost, sim.Snapshot().Costs.Landmark);
        for (int i = 0; i < b.LandmarkResidentsPerStep; i++) sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        Assert.Equal(2 * b.LandmarkBaseCost, sim.Snapshot().Costs.Landmark);
    }

    [Fact]
    public void Floors_alone_do_not_raise_the_landmark_price()
    {
        // Income comes from residents, so building floors without them must not make the sink dearer.
        var (b, _) = TestData.Load();
        var sim = Sim();
        for (int i = 0; i < 40; i++) sim.State.Floors.Add(new Tallyhold.Sim.Core.Floors.Floor(sim.State.NextFloorId++, "park", 0, 0));

        Assert.Equal(b.LandmarkBaseCost, sim.Snapshot().Costs.Landmark);
    }

    [Fact]
    public void A_tower_holds_no_more_than_the_maximum_landmarks()
    {
        var (b, _) = TestData.Load();
        var sim = Sim(coins: long.MaxValue / 4);
        for (int i = 0; i < b.MaxLandmarks; i++) Assert.True(sim.BuildLandmark().Accepted);

        Assert.Equal(ReasonCodes.LandmarkAtMax, sim.BuildLandmark().Reason);
        Assert.Equal(b.MaxLandmarks, sim.State.Landmarks);
    }

    [Fact]
    public void A_landmark_the_player_cannot_afford_is_refused_and_builds_nothing()
    {
        var (b, _) = TestData.Load();
        var sim = Sim(coins: b.LandmarkBaseCost - 1);

        Assert.Equal(ReasonCodes.InsufficientCoins, sim.BuildLandmark().Reason);
        Assert.Equal(0, sim.State.Landmarks);
        Assert.Equal(b.LandmarkBaseCost - 1, sim.State.Wallet.Coins);
    }

    [Fact]
    public void Each_landmark_adds_its_satisfaction_to_every_resident_each_day()
    {
        var none = Sim(residents: 2);
        var three = Sim(residents: 2);
        for (int i = 0; i < 3; i++) three.BuildLandmark();
        var one = Sim(residents: 2);
        one.BuildLandmark();

        none.EndDay();
        one.EndDay();
        three.EndDay();

        int gainOne = one.State.Residents[0].Satisfaction.Raw - none.State.Residents[0].Satisfaction.Raw;
        int gainThree = three.State.Residents[0].Satisfaction.Raw - none.State.Residents[0].Satisfaction.Raw;
        Assert.True(gainOne > 0, "a landmark raises satisfaction");
        Assert.Equal(3 * gainOne, gainThree);
    }

    [Fact]
    public void Landmarks_survive_a_save_and_reload_with_the_same_hash()
    {
        var (b, r) = TestData.Load();
        var sim = Sim();
        sim.BuildLandmark();
        sim.BuildLandmark();
        string json = SaveFormat.Write(sim);

        var loaded = SaveReader.Read(json, b, r);

        Assert.True(loaded.Accepted, loaded.Detail);
        Assert.Equal(2, loaded.Game!.State.Landmarks);
        Assert.Contains("\"landmarks\": 2", json);
    }

    [Fact]
    public void A_version_6_save_loads_with_no_landmarks_and_checks_its_own_hash()
    {
        var (b, r) = TestData.Load();
        string current = SaveFormat.Write(Sim());
        // The same tower as a version 6 file: no landmarks field, and the hash that version carried.
        var sim = Sim();
        string v6 = Regex.Replace(current, "\n  \"landmarks\": [0-9]+,", string.Empty)
            .Replace("\"schemaVersion\": 7", "\"schemaVersion\": 6")
            .Replace(TowerHash.Of(sim.State), TowerHash.OfV6(sim.State));

        var loaded = SaveReader.Read(v6, b, r);

        Assert.True(loaded.Accepted, loaded.Detail);
        Assert.Equal(0, loaded.Game!.State.Landmarks);
    }

    [Fact]
    public void Each_built_landmark_adds_its_upkeep_to_the_daily_cost()
    {
        // Landmarks are an ongoing sink: each one costs upkeep every day, so a bigger collection drains more income.
        var (b, _) = TestData.Load();
        var sim = Sim(coins: 1_000_000);
        long before = sim.Snapshot().UpkeepPerDay;

        Assert.True(sim.BuildLandmark().Accepted);
        Assert.True(sim.BuildLandmark().Accepted);

        Assert.Equal(before + 2 * b.LandmarkUpkeep, sim.Snapshot().UpkeepPerDay);
    }
}
