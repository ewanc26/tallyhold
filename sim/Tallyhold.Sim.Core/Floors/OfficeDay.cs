using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Floors;

/// <summary>
/// Office economy for one day (brief 6.3). Each filled job pays the office's income per job.
/// Every employed resident gains satisfaction. Runs in the income and satisfaction steps.
/// </summary>
public static class OfficeDay
{
    /// <summary>Coins paid by offices for their filled jobs.</summary>
    public static long Income(TowerState s, Balance b) =>
        s.Floors.Where(f => f.IsOffice).Sum(f => (long)Filled(s, f) * b.OfficeIncomePerJob);

    /// <summary>Employed residents gain job satisfaction each day.</summary>
    public static void Satisfaction(TowerState s, Balance b)
    {
        foreach (var r in s.Residents.Where(r => r.IsEmployed))
            r.Satisfaction.Add(b.JobSatisfactionGain);
    }

    /// <summary>Residents currently employed at this office.</summary>
    public static int Filled(TowerState s, Floor office) =>
        s.Residents.Count(r => r.JobFloorId == office.Id);
}
