using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Events;
using Tallyhold.Sim.Core.Floors;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Rules;
using Tallyhold.Sim.Core.Time;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Simulation;

/// <summary>
/// The simulation entry point. Commands mutate state and queue events. EndDay resolves them.
/// Nothing advances while no command or EndDay is called.
/// </summary>
public sealed class Simulation
{
    private readonly Balance _balance;
    private readonly RuleEngine _rules;

    public Simulation(ulong seed, Balance balance, RuleEngine rules)
        : this(new TowerState(seed, balance), balance, rules)
    {
    }

    /// <summary>Continues a tower restored from a save. The state is used as it is.</summary>
    public Simulation(TowerState state, Balance balance, RuleEngine rules)
    {
        _balance = balance;
        _rules = rules;
        State = state;
    }

    public TowerState State { get; }

    /// <summary>Builds a floor of a balance floor kind, or opens a shop of a shop type from data/shops.</summary>
    public CommandResult PlaceFloor(string kind)
    {
        if (_balance.Shops.TryGetValue(kind, out var shop))
            return OpenShop(shop);
        if (!_balance.Floors.TryGetValue(kind, out var spec))
            return CommandResult.Reject(ReasonCodes.UnknownFloorKind);
        if (!State.Wallet.TrySpend(spec.Cost))
            return CommandResult.Reject(ReasonCodes.InsufficientCoins);

        State.Floors.Add(new Floor(State.NextFloorId++, kind, spec.Capacity, spec.Jobs));
        State.Raise("floor_built");
        return CommandResult.Ok();
    }

    private CommandResult OpenShop(ShopSpec shop)
    {
        if (!State.Wallet.TrySpend(shop.Cost))
            return CommandResult.Reject(ReasonCodes.InsufficientCoins);

        State.Floors.Add(new Floor(State.NextFloorId++, shop.Id, 0, 0, new ShopState(shop.StartingStock, shop.StartingDemand)));
        State.Raise("floor_built");
        State.Raise("shop_opened");
        return CommandResult.Ok();
    }

    /// <summary>Sets the rent level. Levels are indices into the balance's RentLevels; a level off the list is rejected.</summary>
    public CommandResult SetRentLevel(int level)
    {
        if (level < 0 || level >= _balance.RentLevels.Count)
            return CommandResult.Reject(ReasonCodes.InvalidRentLevel);
        if (level != State.RentLevel)
        {
            State.RentLevel = level;
            State.Raise("rent_changed");
        }
        return CommandResult.Ok();
    }

    /// <summary>Lets each car carry one more resident on every trip.</summary>
    public CommandResult UpgradeElevatorCapacity()
    {
        if (!State.Elevator.CanUpgradeCapacity)
            return CommandResult.Reject(ReasonCodes.ElevatorAtMaxCapacity);
        if (!State.Wallet.TrySpend(_balance.ElevatorCapacityUpgradeCost))
            return CommandResult.Reject(ReasonCodes.InsufficientCoins);

        State.Elevator.UpgradeCapacity();
        State.Raise("elevator_capacity_upgraded");
        return CommandResult.Ok();
    }

    /// <summary>Adds a car to the shaft. Each car makes its own trips and costs upkeep at the speed tier.</summary>
    public CommandResult AddElevatorCar()
    {
        if (!State.Elevator.CanAddCar)
            return CommandResult.Reject(ReasonCodes.ElevatorAtMaxCars);
        if (!State.Wallet.TrySpend(_balance.ElevatorCarCost))
            return CommandResult.Reject(ReasonCodes.InsufficientCoins);

        State.Elevator.AddCar();
        State.Raise("elevator_car_added");
        return CommandResult.Ok();
    }

    /// <summary>Builds the next landmark. The price rises with each one, and the tower holds MaxLandmarks at most.</summary>
    public CommandResult BuildLandmark()
    {
        if (State.Landmarks >= _balance.MaxLandmarks)
            return CommandResult.Reject(ReasonCodes.LandmarkAtMax);
        if (!State.Wallet.TrySpend(_balance.LandmarkCost(State.Landmarks, State.Residents.Count)))
            return CommandResult.Reject(ReasonCodes.InsufficientCoins);

        State.Landmarks++;
        State.Raise("landmark_built");
        return CommandResult.Ok();
    }

    public CommandResult UpgradeElevator()
    {
        if (!State.Elevator.CanUpgrade)
            return CommandResult.Reject(ReasonCodes.ElevatorAtMaxSpeed);
        if (!State.Wallet.TrySpend(_balance.ElevatorUpgradeCost))
            return CommandResult.Reject(ReasonCodes.InsufficientCoins);

        State.Elevator.Upgrade();
        State.Raise("elevator_upgraded");
        return CommandResult.Ok();
    }

    /// <summary>Lets the hive choose both an office with an open post and the resident to fill it.</summary>
    public CommandResult StaffOffice()
    {
        var hire = HiveChoices.BestHire(State, _balance);
        if (hire is null)
        {
            bool open = State.Floors.Any(f => f.IsOffice && OfficeDay.Filled(State, f) < f.Jobs);
            return CommandResult.Reject(open ? ReasonCodes.NoUnemployedResidents : ReasonCodes.NoOpenJobs);
        }

        hire.Resident.JobFloorId = hire.Office.Id;
        State.Raise("office_staffed");
        return CommandResult.Ok();
    }

    /// <summary>Gives a chosen office post to the unemployed resident the hive scores highest for that office.</summary>
    public CommandResult StaffOffice(int floorId)
    {
        var floor = State.Floors.FirstOrDefault(f => f.Id == floorId);
        if (floor is null) return CommandResult.Reject(ReasonCodes.UnknownFloor);
        if (!floor.IsOffice) return CommandResult.Reject(ReasonCodes.NotAnOffice);
        if (OfficeDay.Filled(State, floor) >= floor.Jobs) return CommandResult.Reject(ReasonCodes.NoOpenJobs);

        var resident = HiveChoices.BestUnemployed(State, _balance, floor);
        if (resident is null) return CommandResult.Reject(ReasonCodes.NoUnemployedResidents);

        resident.JobFloorId = floor.Id;
        State.Raise("office_staffed");
        return CommandResult.Ok();
    }

    /// <summary>Pays RestockCost and refills a shop's stock by its restock amount.</summary>
    public CommandResult RestockShop(int floorId)
    {
        var floor = State.Floors.FirstOrDefault(f => f.Id == floorId);
        if (floor is null) return CommandResult.Reject(ReasonCodes.UnknownFloor);
        if (!floor.IsShop) return CommandResult.Reject(ReasonCodes.NotAShop);
        if (!State.Wallet.TrySpend(_balance.RestockCost))
            return CommandResult.Reject(ReasonCodes.InsufficientCoins);

        floor.Shop!.Stock.Add(_balance.Shops[floor.Kind].RestockAmount);
        State.Raise("floor_restocked");
        return CommandResult.Ok();
    }

    public DayReport EndDay() => DayResolver.Resolve(State, _rules, _balance);

    public TowerSnapshot Snapshot() => TowerSnapshot.Of(State, _balance);
}
