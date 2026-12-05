using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Events;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Random;
using Tallyhold.Sim.Core.Residents;

namespace Tallyhold.Sim.Core.Tower;

/// <summary>The authoritative state of one tower. Owned by the simulation, never by the front-end.</summary>
public sealed class TowerState
{
    public TowerState(ulong seed, Balance balance)
        : this(new DeterministicRng(seed), new Wallet(balance.StartingCoins),
            new Elevator(balance.StartingElevatorSpeed, balance.MaxElevatorSpeed))
    {
    }

    /// <summary>Builds a tower from saved parts. Floors, residents and events are added by the caller.</summary>
    public TowerState(DeterministicRng rng, Wallet wallet, Elevator elevator)
    {
        Rng = rng;
        Wallet = wallet;
        Elevator = elevator;
    }

    public int Day { get; set; }
    public Wallet Wallet { get; }
    public Elevator Elevator { get; }
    public DeterministicRng Rng { get; }
    public List<Floor> Floors { get; } = new();
    public List<Resident> Residents { get; } = new();
    public List<SimEvent> PendingEvents { get; } = new();
    public int NextFloorId { get; set; } = 1;
    public int NextResidentId { get; set; } = 1;

    public int TotalCapacity => Floors.Sum(f => f.Capacity);

    public void Raise(string type) => PendingEvents.Add(new SimEvent(type, Day));
}
