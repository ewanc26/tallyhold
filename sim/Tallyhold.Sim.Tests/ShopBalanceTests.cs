using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Rules;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>
/// Every shop type in the shipped data earns within half to twice the cafe's income over 30 days, in one fixed scenario.
/// A shop that earns under half the cafe feels like a trap; one that earns over twice dominates. The spread should come from shape, not size.
/// </summary>
public class ShopBalanceTests
{
    private const int Days = 30;
    private const ulong Seed = 2026;

    /// <summary>
    /// One home floor, one shop of the given type, and residents arriving at the shipped chance.
    /// Rent is off, so the income is the shop's own. The player restocks the shop whenever it is empty.
    /// </summary>
    private static long ThirtyDayIncome(Balance b, RuleEngine rules, string shopType)
    {
        var quiet = b with { RentPerResident = 0, StartingCoins = 100_000 };
        var sim = new CoreSim(Seed, quiet, rules);
        sim.PlaceFloor("home");
        sim.PlaceFloor(shopType);

        long income = 0;
        for (int day = 0; day < Days; day++)
        {
            var shop = sim.State.Floors.Single(f => f.IsShop);
            if (shop.Shop!.Stock.Value == 0) sim.RestockShop(shop.Id);
            income += sim.EndDay().Income;
        }
        return income;
    }

    [Fact]
    public void Every_shop_type_earns_within_half_to_twice_the_cafe_over_30_days()
    {
        var (b, rules) = TestData.Load();
        long cafe = ThirtyDayIncome(b, rules, "cafe");
        Assert.True(cafe > 0);

        foreach (var id in b.Shops.Keys)
        {
            long income = ThirtyDayIncome(b, rules, id);
            Assert.True(
                income >= cafe / 2 && income <= cafe * 2,
                $"shop '{id}' earned {income} over {Days} days; the cafe earned {cafe}, so the band is {cafe / 2} to {cafe * 2}");
        }
    }

    [Fact]
    public void Each_shop_type_has_its_own_numbers_rather_than_a_copy_of_the_cafe()
    {
        var (b, _) = TestData.Load();
        var cafe = b.Shops["cafe"];

        foreach (var (id, spec) in b.Shops.Where(s => s.Key != "cafe"))
        {
            Assert.NotEqual(cafe, spec with { Id = cafe.Id });
            Assert.Equal(id, spec.Id);
        }
    }
}
