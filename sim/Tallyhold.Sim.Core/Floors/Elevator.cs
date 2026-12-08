namespace Tallyhold.Sim.Core.Floors;

/// <summary>
/// The lobby elevator. Speed is a tier that sets the trips each car completes a day. Capacity is how many residents
/// a car carries on each trip, and Cars is how many cars run the shaft. Daily capacity is what the day can carry, and
/// the commute depends on it (brief 6.6).
/// </summary>
public sealed class Elevator
{
    public Elevator(int speed, int maxSpeed, int capacity, int maxCapacity, int cars, int maxCars)
    {
        MaxSpeed = maxSpeed;
        Speed = Math.Clamp(speed, 1, maxSpeed);
        MaxCapacity = Math.Max(1, maxCapacity);
        Capacity = Math.Clamp(capacity, 1, MaxCapacity);
        MaxCars = Math.Max(1, maxCars);
        Cars = Math.Clamp(cars, 1, MaxCars);
    }

    public int Speed { get; private set; }
    public int MaxSpeed { get; }
    public int Capacity { get; private set; }
    public int MaxCapacity { get; }
    public int Cars { get; private set; }
    public int MaxCars { get; }

    public bool CanUpgrade => Speed < MaxSpeed;
    public bool CanUpgradeCapacity => Capacity < MaxCapacity;
    public bool CanAddCar => Cars < MaxCars;

    /// <summary>Trips the whole shaft completes a day: each car runs its speed tier.</summary>
    public int TripsPerDay => Speed * Cars;

    /// <summary>Residents the shaft can carry in a day.</summary>
    public int DailyCapacity => TripsPerDay * Capacity;

    public void Upgrade()
    {
        if (!CanUpgrade) throw new InvalidOperationException("elevator is at max speed");
        Speed++;
    }

    public void UpgradeCapacity()
    {
        if (!CanUpgradeCapacity) throw new InvalidOperationException("elevator is at max capacity");
        Capacity++;
    }

    public void AddCar()
    {
        if (!CanAddCar) throw new InvalidOperationException("elevator is at max cars");
        Cars++;
    }
}
