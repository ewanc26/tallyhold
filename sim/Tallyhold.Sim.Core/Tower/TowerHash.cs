using System.Globalization;
using System.Text;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Residents;

namespace Tallyhold.Sim.Core.Tower;

/// <summary>
/// A canonical state hash (FNV-1a 64) over the exact integer state, including hidden accumulators.
/// Two runs with the same seed and commands must produce the same hash on the same day.
/// </summary>
public static class TowerHash
{
    /// <summary>The hash of a version 2 state, which includes the hive weights.</summary>
    public static string Of(TowerState s) => Hash(Canonical(s));

    /// <summary>
    /// The hash that version 1 saves carry. It was written before the hive existed, so it has no hive part.
    /// Only the save reader uses it, to check a version 1 file.
    /// </summary>
    public static string OfLegacy(TowerState s) => Hash(LegacyCanonical(s));

    public static string Canonical(TowerState s) => LegacyCanonical(s) + ";hive=" + HivePart(s);

    private static string LegacyCanonical(TowerState s)
    {
        var floors = string.Join(",", s.Floors.Select(f => $"{f.Id}:{f.Kind}:{f.Capacity}{ShopPart(f)}"));
        var residents = string.Join(",", s.Residents.Select(r => $"{r.Id}@{r.HomeFloorId}#{r.Satisfaction.Raw}{JobPart(r)}"));
        return FormattableString.Invariant(
            $"day={s.Day};coins={s.Wallet.Coins};speed={s.Elevator.Speed};rng={s.Rng.State};floors=[{floors}];residents=[{residents}];next={s.NextFloorId}/{s.NextResidentId}");
    }

    private static string Hash(string canonical)
    {
        ulong h = 14695981039346656037UL;
        foreach (byte b in Encoding.UTF8.GetBytes(canonical))
        {
            h ^= b;
            h *= 1099511628211UL;
        }
        return h.ToString("x16", CultureInfo.InvariantCulture);
    }

    /// <summary>Every hive weight, the hidden layer first, then the output layer. Integers only.</summary>
    private static string HivePart(TowerState s) =>
        string.Join(",", s.Hive.HiddenWeights) + "|" + string.Join(",", s.Hive.OutputWeights);

    /// <summary>The office a resident works at. Empty when unemployed.</summary>
    private static string JobPart(Resident r) =>
        r.JobFloorId is null ? string.Empty : $"+job={r.JobFloorId}";

    /// <summary>Shop gauges, both at full accumulator precision. Empty for floors that are not shops.</summary>
    private static string ShopPart(Floor f) =>
        f.Shop is null ? string.Empty : $"~stock={f.Shop.Stock.Raw}/demand={f.Shop.Demand.Raw}";
}
