using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Quantise;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Hive;

/// <summary>One office post the hive chose to fill, and the resident it chose for it.</summary>
public sealed record HiveHire(Floor Office, Resident Resident);

/// <summary>
/// The resident choices the hive makes within the rules (brief 6.9). A resident uses one nearby shop; an office
/// post goes to the highest-scoring office and resident pair. Neutral shop ties prefer a fuller shop, then tower
/// order; job ties keep office and resident order.
/// </summary>
public static class HiveChoices
{
    /// <summary>One shop decision per resident, or none when no shop is in range. Neutral ties prefer stock, then demand, then tower order.</summary>
    public static List<HiveDecision> Shops(TowerState s, Balance b)
    {
        var choices = new List<HiveDecision>();
        int hiveMean = HiveFeatures.MeanSatisfaction(s);
        foreach (var resident in s.Residents)
        {
            HiveDecision? best = null;
            Floor? bestShop = null;
            foreach (var shop in s.Floors.Where(f => f.IsShop))
            {
                if (!ShopDay.InRange(s, resident, shop, b.Shops[shop.Kind].NearbyFloorRange)) continue;
                var decision = s.Hive.DecideShop(HiveFeatures.For(s, b, resident, hiveMean, candidateShop: shop)) with
                {
                    OptionFloorId = shop.Id,
                    ResidentId = resident.Id,
                };
                if (best is null || Better(decision, shop, best, bestShop!))
                {
                    best = decision;
                    bestShop = shop;
                }
            }
            if (best is not null) choices.Add(best);
        }
        return choices;
    }

    /// <summary>A higher score wins; on a neutral tie, a fuller shop wins, then higher demand, then tower order.</summary>
    private static bool Better(HiveDecision candidate, Floor candidateShop, HiveDecision best, Floor bestShop)
    {
        if (candidate.Score != best.Score) return candidate.Score > best.Score;
        var shop = candidateShop.Shop!;
        var current = bestShop.Shop!;
        if (shop.Stock.Value != current.Stock.Value) return shop.Stock.Value > current.Stock.Value;
        return shop.Demand.Value > current.Demand.Value;
    }

    /// <summary>The highest-scoring office and unemployed resident pair, or null when either side is missing.</summary>
    public static HiveHire? BestHire(TowerState s, Balance b)
    {
        int hiveMean = HiveFeatures.MeanSatisfaction(s);
        HiveHire? best = null;
        int bestScore = int.MinValue;
        foreach (var office in s.Floors.Where(f => f.IsOffice && OfficeDay.Filled(s, f) < f.Jobs))
        {
            foreach (var resident in s.Residents.Where(r => !r.IsEmployed))
            {
                var decision = s.Hive.DecideJob(JobInputs(s, b, resident, hiveMean, office));
                if (best is null || decision.Score > bestScore)
                {
                    best = new HiveHire(office, resident);
                    bestScore = decision.Score;
                }
            }
        }
        return best;
    }

    /// <summary>The unemployed resident with the highest job score for this office, or null when nobody is unemployed.</summary>
    public static Resident? BestUnemployed(TowerState s, Balance b, Floor office)
    {
        int hiveMean = HiveFeatures.MeanSatisfaction(s);
        Resident? best = null;
        int bestScore = int.MinValue;
        foreach (var resident in s.Residents.Where(r => !r.IsEmployed))
        {
            var decision = s.Hive.DecideJob(JobInputs(s, b, resident, hiveMean, office));
            if (best is null || decision.Score > bestScore)
            {
                best = resident;
                bestScore = decision.Score;
            }
        }
        return best;
    }

    /// <summary>
    /// One job decision per employed resident, for learning. The inputs use the office's amenity context and its
    /// current open-post share, so the job head learns which workplaces residents chose. Ties do not matter here;
    /// every held job is a chosen job.
    /// </summary>
    public static List<HiveDecision> HeldJobs(TowerState s, Balance b)
    {
        var choices = new List<HiveDecision>();
        int hiveMean = HiveFeatures.MeanSatisfaction(s);
        foreach (var resident in s.Residents.Where(r => r.IsEmployed))
        {
            var office = s.Floors.FirstOrDefault(f => f.Id == resident.JobFloorId);
            var inputs = office is null
                ? HiveFeatures.For(s, b, resident, hiveMean, jobState: Scale.Min)
                : JobInputs(s, b, resident, hiveMean, office);
            var decision = s.Hive.DecideJob(inputs) with
            {
                OptionFloorId = resident.JobFloorId ?? 0,
                ResidentId = resident.Id,
            };
            choices.Add(decision);
        }
        return choices;
    }

    /// <summary>
    /// Job inputs for one office: nearby amenities around the office, and the share of posts still open. A full
    /// office reads as no job state, because there is no post to take.
    /// </summary>
    private static int[] JobInputs(TowerState s, Balance b, Resident resident, int hiveMean, Floor office)
    {
        int open = office.Jobs - OfficeDay.Filled(s, office);
        int jobState = open <= 0 ? Scale.Min : Scale.Clamp(open * Scale.Max / office.Jobs);
        return HiveFeatures.For(s, b, resident, hiveMean, jobState: jobState, amenityCenter: office);
    }
}
