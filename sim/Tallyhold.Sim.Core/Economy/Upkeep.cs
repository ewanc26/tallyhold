using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Economy;

/// <summary>
/// What the tower costs to keep running each day: the upkeep of every floor and shop, and the elevator's running
/// cost for its speed tier (brief 6.8). Derived from the state and the balance, so it is never stored.
/// </summary>
public static class Upkeep
{
    public static long PerDay(TowerState s, Balance b)
    {
        long total = s.Elevator.Speed * s.Elevator.Cars * b.ElevatorRunningCostPerSpeed + s.Landmarks * b.LandmarkUpkeep;
        foreach (var floor in s.Floors)
        {
            if (floor.IsShop)
            {
                total += b.Shops.TryGetValue(floor.Kind, out var shop) ? shop.Upkeep : 0;
            }
            else
            {
                total += b.Floors.TryGetValue(floor.Kind, out var spec) ? spec.Upkeep : 0;
            }
        }
        return total;
    }
}
