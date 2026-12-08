using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Residents;
using Tallyhold.Sim.Core.Rules;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Time;

/// <summary>
/// Resolves one day in fixed order: events, rules, elevator trips, resident moves, income, satisfaction.
/// Nothing here depends on wall-clock time or on the front-end.
/// </summary>
public static class DayResolver
{
    public static DayReport Resolve(TowerState s, RuleEngine rules, Balance b)
    {
        int day = s.Day;
        // The reward baseline. The start of a day is the end of the one before, so nothing extra is saved.
        int startMean = HiveFeatures.MeanSatisfaction(s);

        // 1 and 2: events, then rules that react to them.
        s.Raise("day_started");
        var events = s.PendingEvents.ToList();
        s.PendingEvents.Clear();
        var firings = rules.Dispatch(events, s);

        // 3: elevator trips for the day come from the speed tier.
        int trips = s.Elevator.TripsPerDay;

        // 4: resident moves. Arrivals use the seeded RNG; departures use the satisfaction threshold. The hive
        // chooses each resident's shop, and records the jobs residents hold for the day's learning.
        int arrivals = TryArrive(s, b);
        var decisions = new List<HiveDecision>();
        int departures = Depart(s, b, decisions);
        var shopChoices = HiveChoices.Shops(s, b);
        decisions.AddRange(shopChoices);
        decisions.AddRange(HiveChoices.HeldJobs(s, b));

        // 5: income from residents who are content enough to pay rent, and from stocked shops.
        long income = 0;
        long rent = b.RentFor(s.RentLevel);
        int withoutRent = 0;
        foreach (var r in s.Residents)
        {
            if (r.Satisfaction.Value >= b.RentSatisfactionThreshold) income += rent;
            else withoutRent++;
        }
        income += ShopDay.Income(s, b, shopChoices) + OfficeDay.Income(s, b);
        s.Wallet.Earn(income);

        // 5b: upkeep is paid from the day's coins. Whatever cannot be paid is a shortfall, which costs satisfaction.
        long expenses = Upkeep.PerDay(s, b);
        long paid = Math.Min(expenses, s.Wallet.Coins);
        s.Wallet.TrySpend(paid);
        long shortfall = expenses - paid;

        // 6: satisfaction moves with commute time and with the empty shops residents chose.
        foreach (var r in s.Residents)
        {
            // The commute is met when the shaft can carry every resident in a day (brief 6.6).
            r.Satisfaction.Add(s.Elevator.DailyCapacity >= s.Residents.Count ? b.CommuteGain : -b.CommuteLoss);
            r.Satisfaction.Add(b.RentLevels[s.RentLevel].Satisfaction);
            r.Satisfaction.Add(s.Landmarks * b.LandmarkSatisfaction);
        }
        if (shortfall > 0)
        {
            foreach (var r in s.Residents) r.Satisfaction.Add(-b.UnpaidSatisfactionLoss);
        }
        ShopDay.Satisfaction(s, b, shopChoices);
        OfficeDay.Satisfaction(s, b);

        // 7: the hive learns once the day's satisfaction and income are known (brief 6.9).
        int reward = HiveLearning.Reward(startMean, HiveFeatures.MeanSatisfaction(s), income, b.RequireHive());
        HiveLearning.Apply(s.Hive, decisions, reward);

        s.Day++;
        return new DayReport(day, trips, arrivals, departures, income, expenses, shortfall, withoutRent, firings, events);
    }

    private static int TryArrive(TowerState s, Balance b)
    {
        // Nobody moves in past what the shaft can carry in a day: a tower over that line puts every resident on the
        // congestion penalty, and they leave (brief 6.6).
        if (s.Residents.Count >= s.TotalCapacity || s.Residents.Count >= s.Elevator.DailyCapacity) return 0;
        if (s.Rng.Below(100) >= b.ArrivalChancePercent) return 0;

        foreach (var floor in s.Floors)
        {
            int occupants = s.Residents.Count(r => r.HomeFloorId == floor.Id);
            if (occupants < floor.Capacity)
            {
                s.Residents.Add(new Resident(s.NextResidentId++, floor.Id, b.StartingSatisfaction));
                return 1;
            }
        }
        return 0;
    }

    /// <summary>
    /// The rule sets the leave threshold. A resident below it is eligible to leave, and the hive decides which
    /// eligible residents actually go (brief 6.9). Residents at or above the threshold always stay.
    /// </summary>
    private static int Depart(TowerState s, Balance b, List<HiveDecision> decisions)
    {
        int hiveMean = HiveFeatures.MeanSatisfaction(s);
        var leaving = new HashSet<Resident>();
        foreach (var r in s.Residents)
        {
            if (r.Satisfaction.Value >= b.LeaveSatisfactionThreshold) continue;
            var decision = s.Hive.Decide(HiveFeatures.For(s, b, r, hiveMean));
            decisions.Add(decision);
            if (decision.Leave) leaving.Add(r);
        }
        return s.Residents.RemoveAll(leaving.Contains);
    }
}
