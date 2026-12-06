using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Floors;

/// <summary>
/// Shop economy for one day (brief 6.5). Demand follows the residents who choose a shop, and falls when it is out
/// of stock. Sales draw down stock and earn coins only while the shop is stocked. Residents who chose an empty
/// shop lose satisfaction; a resident who chose another shop is not affected.
/// </summary>
public static class ShopDay
{
    /// <summary>Updates demand, sells from stock, and returns the coins earned. Runs in the income step.</summary>
    public static long Income(TowerState s, Balance b, IReadOnlyList<HiveDecision> choices)
    {
        long earned = 0;
        foreach (var shop in s.Floors.Where(f => f.IsShop))
        {
            var spec = b.Shops[shop.Kind];
            var state = shop.Shop!;
            int choosers = choices.Count(d => d.Choice == HiveChoice.Shop && d.OptionFloorId == shop.Id);
            bool stocked = state.Stock.Value > 0;

            int demandChange = choosers * spec.DemandGainPerResident - spec.DemandDecayPerDay;
            if (!stocked) demandChange -= spec.OutOfStockDemandDrop;
            state.Demand.Add(demandChange);

            if (!stocked) continue;
            int units = Math.Min(state.Stock.Value, state.Demand.Value / spec.DemandPerUnit);
            state.Stock.Add(-units);
            earned += (long)units * spec.PricePerUnit;
        }
        return earned;
    }

    /// <summary>Residents who chose an empty shop lose satisfaction. Runs in the satisfaction step.</summary>
    public static void Satisfaction(TowerState s, Balance b, IReadOnlyList<HiveDecision> choices)
    {
        foreach (var choice in choices.Where(d => d.Choice == HiveChoice.Shop))
        {
            var shop = s.Floors.FirstOrDefault(f => f.Id == choice.OptionFloorId);
            if (shop?.Shop is null || shop.Shop.Stock.Value != 0) continue;
            var resident = s.Residents.FirstOrDefault(r => r.Id == choice.ResidentId);
            resident?.Satisfaction.Add(-b.Shops[shop.Kind].OutOfStockSatisfactionLoss);
        }
    }

    /// <summary>True when the resident's home floor is within range floors of the shop, by position in the tower.</summary>
    public static bool InRange(TowerState s, Resident resident, Floor shop, int range)
    {
        int home = s.Floors.FindIndex(f => f.Id == resident.HomeFloorId);
        int at = s.Floors.IndexOf(shop);
        return home >= 0 && at >= 0 && Math.Abs(home - at) <= range;
    }

    /// <summary>Residents whose home floor is within range floors of the shop, by position in the tower.</summary>
    public static IEnumerable<Resident> NearbyResidents(TowerState s, Floor shop, int range) =>
        s.Residents.Where(r => InRange(s, r, shop, range));
}
