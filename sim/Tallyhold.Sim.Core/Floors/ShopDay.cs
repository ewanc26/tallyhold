using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Floors;

/// <summary>
/// Shop economy for one day (brief 6.5). Demand follows the residents near a shop and falls when it is out of stock.
/// Sales draw down stock and earn coins only while the shop is stocked. Empty shops cost nearby residents satisfaction.
/// </summary>
public static class ShopDay
{
    /// <summary>Updates demand, sells from stock, and returns the coins earned. Runs in the income step.</summary>
    public static long Income(TowerState s, Balance b)
    {
        long earned = 0;
        foreach (var shop in s.Floors.Where(f => f.IsShop))
        {
            var spec = b.Shops[shop.Kind];
            var state = shop.Shop!;
            int nearby = NearbyResidents(s, shop, spec.NearbyFloorRange).Count();
            bool stocked = state.Stock.Value > 0;

            int demandChange = nearby * spec.DemandGainPerResident - spec.DemandDecayPerDay;
            if (!stocked) demandChange -= spec.OutOfStockDemandDrop;
            state.Demand.Add(demandChange);

            if (!stocked) continue;
            int units = Math.Min(state.Stock.Value, state.Demand.Value / spec.DemandPerUnit);
            state.Stock.Add(-units);
            earned += (long)units * spec.PricePerUnit;
        }
        return earned;
    }

    /// <summary>Residents near an empty shop lose satisfaction. Runs in the satisfaction step.</summary>
    public static void Satisfaction(TowerState s, Balance b)
    {
        foreach (var shop in s.Floors.Where(f => f.IsShop && f.Shop!.Stock.Value == 0))
        {
            var spec = b.Shops[shop.Kind];
            foreach (var r in NearbyResidents(s, shop, spec.NearbyFloorRange))
                r.Satisfaction.Add(-spec.OutOfStockSatisfactionLoss);
        }
    }

    /// <summary>Residents whose home floor is within range floors of the shop, by position in the tower.</summary>
    public static IEnumerable<Resident> NearbyResidents(TowerState s, Floor shop, int range)
    {
        int at = s.Floors.IndexOf(shop);
        return s.Residents.Where(r => Math.Abs(s.Floors.FindIndex(f => f.Id == r.HomeFloorId) - at) <= range);
    }
}
