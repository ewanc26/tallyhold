namespace Tallyhold.Sim.Core.Floors;

/// <summary>The lobby elevator. Speed is a tier that sets how many trips it completes per day.</summary>
public sealed class Elevator
{
    public Elevator(int speed, int maxSpeed)
    {
        MaxSpeed = maxSpeed;
        Speed = Math.Clamp(speed, 1, maxSpeed);
    }

    public int Speed { get; private set; }
    public int MaxSpeed { get; }

    public bool CanUpgrade => Speed < MaxSpeed;

    public void Upgrade()
    {
        if (!CanUpgrade) throw new InvalidOperationException("elevator is at max speed");
        Speed++;
    }
}
