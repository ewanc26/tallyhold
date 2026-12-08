using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Quantise;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Hive;

/// <summary>
/// The network inputs for one resident (brief 6.9). Each value is on the 0 to 100 scale. The last input is a
/// constant bias. Order: satisfaction, commute, congestion, job state, nearby stock, nearby demand, hive mean
/// satisfaction, bias.
/// </summary>
public static class HiveFeatures
{
    /// <summary>Number of data inputs, without the bias.</summary>
    public const int Count = 7;

    /// <summary>Mean satisfaction of all residents, on the raw accumulator scale. Zero for an empty tower.</summary>
    public static int MeanSatisfaction(TowerState s) =>
        s.Residents.Count == 0 ? 0 : (int)(s.Residents.Sum(r => (long)r.Satisfaction.Raw) / s.Residents.Count);

    /// <summary>
    /// Builds the inputs for one resident. Commute is the share of residents the elevator can serve today.
    /// Congestion is how full the tower is. Nearby stock and demand average the shops within each shop's range,
    /// or describe one candidate shop when one is passed. A candidate shop overrides the amenity context; otherwise
    /// an amenity centre, such as an office, can be used instead of the resident's home. Job state can be overridden
    /// so a held job is scored as the resident saw it when unemployed.
    /// </summary>
    public static int[] For(TowerState s, Balance b, Resident r, int hiveMean, Floor? candidateShop = null,
        int? jobState = null, Floor? amenityCenter = null)
    {
        int residents = s.Residents.Count;
        int commute = residents == 0 ? Scale.Max : Scale.Clamp(s.Elevator.DailyCapacity * 100 / residents);
        int congestion = s.TotalCapacity == 0 ? 0 : Scale.Clamp(residents * 100 / s.TotalCapacity);

        int home = s.Floors.FindIndex(f => f.Id == r.HomeFloorId);
        int center = amenityCenter is null ? home : s.Floors.IndexOf(amenityCenter);
        int stockSum = 0, demandSum = 0, shops = 0;
        if (candidateShop is not null)
        {
            stockSum = candidateShop.Shop!.Stock.Value;
            demandSum = candidateShop.Shop.Demand.Value;
            shops = 1;
        }
        else
        {
            for (int i = 0; i < s.Floors.Count; i++)
            {
                var floor = s.Floors[i];
                if (!floor.IsShop) continue;
                if (Math.Abs(i - center) > b.Shops[floor.Kind].NearbyFloorRange) continue;
                stockSum += floor.Shop!.Stock.Value;
                demandSum += floor.Shop.Demand.Value;
                shops++;
            }
        }

        var inputs = new int[HiveNetwork.InputCount];
        inputs[0] = r.Satisfaction.Value;
        inputs[1] = commute;
        inputs[2] = congestion;
        inputs[3] = jobState ?? (r.IsEmployed ? Scale.Max : Scale.Min);
        inputs[4] = shops == 0 ? 0 : stockSum / shops;
        inputs[5] = shops == 0 ? 0 : demandSum / shops;
        inputs[6] = Scale.Clamp(hiveMean);
        inputs[7] = HiveNetwork.BiasInput;
        return inputs;
    }
}
