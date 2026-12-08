using System.Text.RegularExpressions;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Simulation;
using Tallyhold.Sim.Core.Tower;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The rent lever: what each level pays, what it does to residents, the command, and saving the choice.</summary>
public class RentLevelTests
{
    /// <summary>Arrivals and departures are off, and a single satisfied resident pays rent.</summary>
    private static CoreSim SimWithResident(int level)
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(1, b with { ArrivalChancePercent = 0, StartingCoins = 1_000 }, r);
        sim.PlaceFloor("home");
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, 50));
        Assert.True(sim.SetRentLevel(level).Accepted);
        return sim;
    }

    [Fact]
    public void Each_level_pays_its_percentage_of_the_base_rent_exactly()
    {
        var (b, _) = TestData.Load();

        Assert.Equal(new long[] { 3, 5, 7, 10 }, Enumerable.Range(0, b.RentLevels.Count).Select(b.RentFor).ToArray());
    }

    [Fact]
    public void A_new_tower_starts_at_the_balance_starting_level()
    {
        var (b, _) = TestData.Load();
        var sim = SimWithResident(b.StartingRentLevel);

        Assert.Equal(b.StartingRentLevel, sim.Snapshot().RentLevel);
    }

    [Fact]
    public void A_higher_rent_level_earns_more_from_the_same_satisfied_resident()
    {
        var (b, _) = TestData.Load();
        var low = SimWithResident(1);
        var high = SimWithResident(3);

        var lowReport = low.EndDay();
        var highReport = high.EndDay();

        Assert.Equal(b.RentFor(3) - b.RentFor(1), highReport.Income - lowReport.Income);
    }

    [Fact]
    public void A_higher_rent_level_costs_residents_satisfaction_each_day()
    {
        var (b, _) = TestData.Load();
        var fair = SimWithResident(1);
        var dear = SimWithResident(3);

        fair.EndDay();
        dear.EndDay();

        // The two towers differ only in rent, so the gap in the hidden accumulator is the level's daily change.
        int gap = dear.State.Residents[0].Satisfaction.Raw - fair.State.Residents[0].Satisfaction.Raw;
        Assert.Equal(b.RentLevels[3].Satisfaction - b.RentLevels[1].Satisfaction, gap);
    }

    [Fact]
    public void A_level_off_the_list_is_rejected_and_the_level_is_kept()
    {
        var sim = SimWithResident(1);

        var below = sim.SetRentLevel(-1);
        var above = sim.SetRentLevel(99);

        Assert.Equal(ReasonCodes.InvalidRentLevel, below.Reason);
        Assert.Equal(ReasonCodes.InvalidRentLevel, above.Reason);
        Assert.Equal(1, sim.State.RentLevel);
    }

    [Fact]
    public void A_chosen_level_survives_a_save_and_resaves_to_the_same_bytes()
    {
        var (b, r) = TestData.Load();
        var sim = SimWithResident(3);
        string json = SaveFormat.Write(sim);

        var loaded = SaveReader.Read(json, b, r);

        Assert.True(loaded.Accepted);
        Assert.Equal(3, loaded.Game!.State.RentLevel);
        Assert.Equal(json, SaveFormat.Write(loaded.Game!));
    }

    [Fact]
    public void A_version_4_save_loads_at_the_starting_level_and_checks_its_own_hash()
    {
        var (b, r) = TestData.Load();
        var sim = SimWithResident(b.StartingRentLevel);
        string v5 = SaveFormat.Write(sim);
        // Rebuild the same tower as a version 4 file: no rent level, and the hash that version carried.
        string v4 = WithoutElevatorFields(v5)
            .Replace("\"schemaVersion\": 6", "\"schemaVersion\": 4")
            .Replace($"  \"rentLevel\": {b.StartingRentLevel},\n", string.Empty)
            .Replace(TowerHash.Of(sim.State), TowerHash.OfV4(sim.State));

        var loaded = SaveReader.Read(v4, b, r);

        Assert.True(loaded.Accepted, loaded.Detail);
        Assert.Equal(b.StartingRentLevel, loaded.Game!.State.RentLevel);
    }

    /// <summary>A current save with the version 6 elevator fields removed, so it reads as an older file.</summary>
    internal static string WithoutElevatorFields(string json) =>
        Regex.Replace(json, "\n  \"elevator(Capacity|Cars)\": [0-9]+,", string.Empty);
}
