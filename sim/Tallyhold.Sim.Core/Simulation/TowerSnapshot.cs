using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Simulation;

/// <summary>
/// A built floor. Stock and Demand are quantised shop gauges, and 0 for floors that are not shops.
/// Jobs is the office's post count and Filled the posts held, both 0 for floors that are not offices.
/// </summary>
public sealed record FloorView(int Id, string Kind, int Capacity, int Occupants, int Stock, int Demand, int Jobs, int Filled, bool IsShop, bool IsOffice);

/// <summary>A resident as the front-end sees them. Satisfaction is the quantised value, never the raw accumulator.</summary>
/// <summary>JobFloorId is the office the resident works at, or null while unemployed.</summary>
public sealed record ResidentView(int Id, int HomeFloorId, int Satisfaction, int? JobFloorId);

/// <summary>A read-only view of the tower, built on request. Plain values only, so it crosses the boundary cleanly.</summary>
public sealed record TowerSnapshot(
    int Day,
    long Coins,
    int ElevatorSpeed,
    IReadOnlyList<FloorView> Floors,
    IReadOnlyList<ResidentView> Residents,
    string StateHash)
{
    public static TowerSnapshot Of(TowerState s) => new(
        s.Day,
        s.Wallet.Coins,
        s.Elevator.Speed,
        s.Floors.Select(f => new FloorView(f.Id, f.Kind, f.Capacity,
            s.Residents.Count(r => r.HomeFloorId == f.Id),
            f.Shop?.Stock.Value ?? 0, f.Shop?.Demand.Value ?? 0,
            f.Jobs, OfficeDay.Filled(s, f), f.IsShop, f.IsOffice)).ToList(),
        s.Residents.Select(r => new ResidentView(r.Id, r.HomeFloorId, r.Satisfaction.Value, r.JobFloorId)).ToList(),
        TowerHash.Of(s));
}
