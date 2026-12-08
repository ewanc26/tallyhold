using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Events;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Random;
using Tallyhold.Sim.Core.Residents;

namespace Tallyhold.Sim.Core.Tower;

/// <summary>The authoritative state of one tower. Owned by the simulation, never by the front-end.</summary>
public sealed class TowerState
{
    public TowerState(ulong seed, Balance balance)
        : this(new DeterministicRng(seed), new Wallet(balance.StartingCoins),
            new Elevator(balance.StartingElevatorSpeed, balance.MaxElevatorSpeed,
                balance.StartingElevatorCapacity, balance.MaxElevatorCapacity, balance.StartingElevatorCars, balance.MaxElevatorCars),
            HiveNetwork.Initial(balance.RequireHive()))
    {
        RentLevel = balance.StartingRentLevel;
    }

    /// <summary>Builds a tower from saved parts. Floors, residents and events are added by the caller.</summary>
    public TowerState(DeterministicRng rng, Wallet wallet, Elevator elevator, HiveNetwork hive)
    {
        Rng = rng;
        Wallet = wallet;
        Elevator = elevator;
        Hive = hive;
    }

    public int Day { get; set; }

    /// <summary>The rent level the player chose, an index into the balance's RentLevels. It is part of the hash and of every save.</summary>
    public int RentLevel { get; set; }

    /// <summary>Landmarks the player has built, at most the balance's MaxLandmarks. It is part of the hash and of every save.</summary>
    public int Landmarks { get; set; }

    /// <summary>True when a debug save editor wrote this state. The tag is kept in every later save (brief 7.5).</summary>
    public bool Edited { get; set; }
    public Wallet Wallet { get; }
    public Elevator Elevator { get; }
    public DeterministicRng Rng { get; }

    /// <summary>The hive network that makes resident choices (brief 6.9). It is part of the hash and of every save.</summary>
    public HiveNetwork Hive { get; set; }
    public List<Floor> Floors { get; } = new();
    public List<Resident> Residents { get; } = new();
    public List<SimEvent> PendingEvents { get; } = new();
    public int NextFloorId { get; set; } = 1;
    public int NextResidentId { get; set; } = 1;

    public int TotalCapacity => Floors.Sum(f => f.Capacity);

    public void Raise(string type) => PendingEvents.Add(new SimEvent(type, Day));
}
