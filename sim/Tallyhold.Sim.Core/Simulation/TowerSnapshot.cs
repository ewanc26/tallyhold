using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Simulation;

/// <summary>A built floor. Stock and Demand are quantised shop gauges, and 0 for floors that are not shops.</summary>
public sealed record FloorView(int Id, string Kind, int Capacity, int Occupants, int Stock, int Demand);

/// <summary>A resident as the front-end sees them. Satisfaction is the quantised value, never the raw accumulator.</summary>
public sealed record ResidentView(int Id, int HomeFloorId, int Satisfaction);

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
            f.Shop?.Stock.Value ?? 0, f.Shop?.Demand.Value ?? 0)).ToList(),
        s.Residents.Select(r => new ResidentView(r.Id, r.HomeFloorId, r.Satisfaction.Value)).ToList(),
        TowerHash.Of(s));
}
