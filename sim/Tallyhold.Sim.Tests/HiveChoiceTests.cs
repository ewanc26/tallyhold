using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Residents;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>The hive's shop and job choices: who shops where, who fills a post, and what learning touches.</summary>
public class HiveChoiceTests
{
    private static CoreSim Quiet(Balance? balance = null)
    {
        var (b, r) = TestData.Load();
        return new CoreSim(1, (balance ?? b) with
        {
            StartingCoins = 1_000,
            ArrivalChancePercent = 0,
            RentPerResident = 0,
        }, r);
    }

    private static void AddResident(CoreSim sim, int satisfaction) =>
        sim.State.Residents.Add(new Resident(sim.State.NextResidentId++, 1, satisfaction));

    [Fact]
    public void A_resident_chooses_one_nearby_shop_and_only_that_shops_demand_rises()
    {
        var (b, _) = TestData.Load();
        var sim = Quiet(b);
        sim.PlaceFloor("home");
        sim.PlaceFloor("cafe");
        sim.PlaceFloor("bakery");
        AddResident(sim, 50);

        var shopChoices = HiveChoices.Shops(sim.State, b);

        Assert.Single(shopChoices);
        Assert.Equal(HiveChoice.Shop, shopChoices[0].Choice);
        Assert.Equal(2, shopChoices[0].OptionFloorId);
        Assert.Equal(1, shopChoices[0].ResidentId);

        var cafe = sim.State.Floors.Single(f => f.Id == 2);
        var bakery = sim.State.Floors.Single(f => f.Id == 3);
        int cafeDemand = cafe.Shop!.Demand.Raw;
        int bakeryDemand = bakery.Shop!.Demand.Raw;

        ShopDay.Income(sim.State, b, shopChoices);

        Assert.True(cafe.Shop.Demand.Raw > cafeDemand);
        Assert.True(bakery.Shop.Demand.Raw < bakeryDemand);
    }

    [Fact]
    public void A_stocked_shop_wins_a_neutral_tie()
    {
        var (b, _) = TestData.Load();
        var sim = Quiet(b);
        sim.PlaceFloor("home");
        sim.PlaceFloor("cafe");
        sim.PlaceFloor("bakery");
        AddResident(sim, 50);
        var cafe = sim.State.Floors.Single(f => f.Id == 2);
        cafe.Shop!.Stock.Add(-cafe.Shop.Stock.Value);

        var shopChoices = HiveChoices.Shops(sim.State, b);

        Assert.Single(shopChoices);
        Assert.Equal(3, shopChoices[0].OptionFloorId);
    }

    [Fact]
    public void A_shop_out_of_range_is_never_chosen()
    {
        var (b, _) = TestData.Load();
        var sim = Quiet(b);
        sim.PlaceFloor("home");
        sim.PlaceFloor("park");
        sim.PlaceFloor("park");
        sim.PlaceFloor("cafe");
        AddResident(sim, 50);

        Assert.Empty(HiveChoices.Shops(sim.State, b));
    }

    [Fact]
    public void Only_a_resident_who_chose_an_empty_shop_loses_satisfaction()
    {
        var (b, _) = TestData.Load();
        var sim = Quiet(b);
        sim.PlaceFloor("home");
        sim.PlaceFloor("cafe");
        AddResident(sim, 50);
        AddResident(sim, 50);
        var shop = sim.State.Floors.Single(f => f.IsShop);
        shop.Shop!.Stock.Add(-shop.Shop.Stock.Value);
        int firstBefore = sim.State.Residents[0].Satisfaction.Raw;
        int secondBefore = sim.State.Residents[1].Satisfaction.Raw;
        var choice = new HiveDecision([], [], 0, false, HiveChoice.Shop, shop.Id, sim.State.Residents[0].Id);

        ShopDay.Satisfaction(sim.State, b, [choice]);

        Assert.Equal(firstBefore - b.Shops[shop.Kind].OutOfStockSatisfactionLoss,
            sim.State.Residents[0].Satisfaction.Raw);
        Assert.Equal(secondBefore, sim.State.Residents[1].Satisfaction.Raw);
    }

    [Fact]
    public void Hive_staffing_chooses_the_office_as_well_as_the_resident()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(1, b with { StartingCoins = 1_000, ArrivalChancePercent = 0 }, r);
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        sim.PlaceFloor("office");
        AddResident(sim, 50);
        AddResident(sim, 50);
        sim.State.Residents[0].JobFloorId = 2;

        // The job head sees only the office's open-post share: office 2 is half full, office 3 is empty.
        var spec = b.Hive!;
        var hidden = new int[spec.HiddenSize * HiveNetwork.InputCount];
        hidden[3] = HiveNetwork.WeightOne;
        var leave = new int[spec.HiddenSize + 1];
        var shop = new int[spec.HiddenSize + 1];
        var job = new int[spec.HiddenSize + 1];
        job[0] = HiveNetwork.WeightOne;
        sim.State.Hive = new HiveNetwork(spec, hidden, leave, shop, job);

        Assert.True(sim.StaffOffice().Accepted);

        Assert.Equal(3, sim.State.Residents[1].JobFloorId);
    }

    [Fact]
    public void Staffing_an_office_gives_the_post_to_the_highest_job_score()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(1, b with { StartingCoins = 1_000, ArrivalChancePercent = 0 }, r);
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        AddResident(sim, 20);
        AddResident(sim, 80);

        // A hand-built hive: hidden unit 0 reads satisfaction, and the job head reads that unit.
        var spec = b.Hive!;
        var hidden = new int[spec.HiddenSize * HiveNetwork.InputCount];
        hidden[0] = HiveNetwork.WeightOne;
        var leave = new int[spec.HiddenSize + 1];
        var shop = new int[spec.HiddenSize + 1];
        var job = new int[spec.HiddenSize + 1];
        job[0] = HiveNetwork.WeightOne;
        sim.State.Hive = new HiveNetwork(spec, hidden, leave, shop, job);

        Assert.True(sim.StaffOffice(2).Accepted);

        Assert.Null(sim.State.Residents[0].JobFloorId);
        Assert.Equal(2, sim.State.Residents[1].JobFloorId);
    }

    [Fact]
    public void Hive_staffing_reports_the_missing_side()
    {
        var (b, r) = TestData.Load();
        var noOffice = new CoreSim(1, b with { ArrivalChancePercent = 0 }, r);
        noOffice.PlaceFloor("home");
        AddResident(noOffice, 50);
        Assert.Equal(Tallyhold.Sim.Core.Simulation.ReasonCodes.NoOpenJobs, noOffice.StaffOffice().Reason);

        var noResident = new CoreSim(1, b with { ArrivalChancePercent = 0 }, r);
        noResident.PlaceFloor("office");
        Assert.Equal(Tallyhold.Sim.Core.Simulation.ReasonCodes.NoUnemployedResidents,
            noResident.StaffOffice().Reason);
    }

    [Fact]
    public void A_held_job_and_a_shop_choice_change_their_own_output_heads()
    {
        var (b, r) = TestData.Load();
        var sim = new CoreSim(1, b with { StartingCoins = 1_000, ArrivalChancePercent = 0 }, r);
        sim.PlaceFloor("home");
        sim.PlaceFloor("cafe");
        sim.PlaceFloor("office");
        AddResident(sim, 80);
        sim.StaffOffice(3);
        var shopBefore = sim.State.Hive.ShopWeights.ToArray();
        var jobBefore = sim.State.Hive.JobWeights.ToArray();

        sim.EndDay();

        Assert.NotEqual(shopBefore, sim.State.Hive.ShopWeights.ToArray());
        Assert.NotEqual(jobBefore, sim.State.Hive.JobWeights.ToArray());
    }
}
