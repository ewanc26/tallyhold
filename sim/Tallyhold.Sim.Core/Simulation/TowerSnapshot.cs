using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Simulation;

/// <summary>
/// A built floor. Stock and Demand are quantised shop gauges, and 0 for floors that are not shops.
/// Jobs is the office's post count and Filled the posts held, both 0 for floors that are not offices.
/// </summary>
public sealed record FloorView(int Id, string Kind, int Capacity, int Occupants, int Stock, int Demand, int Jobs, int Filled, bool IsShop, bool IsOffice);

/// <summary>
/// What each purchase costs, read from the balance: floor kinds, shop types, the elevator upgrade and a shop restock.
/// The front-end shows these beside the actions; it does not decide them.
/// </summary>
public sealed record CostView(
    IReadOnlyDictionary<string, long> Floors,
    IReadOnlyDictionary<string, long> Shops,
    long ElevatorUpgrade,
    long Restock,
    long ElevatorCapacity,
    long ElevatorCar,
    long Landmark);

/// <summary>A rent level as the player sees it: the rent a resident pays at it, and the satisfaction change each day.</summary>
public sealed record RentLevelView(long Rent, int Satisfaction);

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
    CostView Costs,
    long UpkeepPerDay,
    int RentLevel,
    IReadOnlyList<RentLevelView> RentLevels,
    int OpenJobs,
    int Unemployed,
    int FreeRooms,
    int ElevatorCapacity,
    int ElevatorCars,
    int DailyCapacity,
    int Landmarks,
    int MaxLandmarks,
    string StateHash)
{
    public static TowerSnapshot Of(TowerState s, Balance b) => new(
        s.Day,
        s.Wallet.Coins,
        s.Elevator.Speed,
        s.Floors.Select(f => new FloorView(f.Id, f.Kind, f.Capacity,
            s.Residents.Count(r => r.HomeFloorId == f.Id),
            f.Shop?.Stock.Value ?? 0, f.Shop?.Demand.Value ?? 0,
            f.Jobs, OfficeDay.Filled(s, f), f.IsShop, f.IsOffice)).ToList(),
        s.Residents.Select(r => new ResidentView(r.Id, r.HomeFloorId, r.Satisfaction.Value, r.JobFloorId)).ToList(),
        new CostView(
            b.Floors.ToDictionary(kv => kv.Key, kv => kv.Value.Cost, StringComparer.Ordinal),
            b.Shops.ToDictionary(kv => kv.Key, kv => kv.Value.Cost, StringComparer.Ordinal),
            b.ElevatorUpgradeCost,
            b.RestockCost,
            b.ElevatorCapacityUpgradeCost,
            b.ElevatorCarCost,
            b.LandmarkCost(s.Landmarks, s.Residents.Count)),
        Upkeep.PerDay(s, b),
        s.RentLevel,
        b.RentLevels.Select((level, i) => new RentLevelView(b.RentFor(i), level.Satisfaction)).ToList(),
        s.Floors.Where(f => f.IsOffice).Sum(f => Math.Max(0, f.Jobs - OfficeDay.Filled(s, f))),
        s.Residents.Count(r => r.JobFloorId is null),
        Math.Max(0, s.TotalCapacity - s.Residents.Count),
        s.Elevator.Capacity,
        s.Elevator.Cars,
        s.Elevator.DailyCapacity,
        s.Landmarks,
        b.MaxLandmarks,
        TowerHash.Of(s));
}
