using System.Text.Json;
using Tallyhold.Sim.Core.Data;
using Tallyhold.Sim.Core.Hive;

namespace Tallyhold.Sim.Core.Economy;

/// <summary>
/// Tuning numbers, read from data/balance. Every value must be a JSON integer;
/// a non-integer number in the file is a load error.
/// </summary>
public sealed record Balance
{
    public const int SupportedSchemaVersion = 1;

    public required long StartingCoins { get; init; }
    public required int StartingElevatorSpeed { get; init; }
    public required int MaxElevatorSpeed { get; init; }
    public required long ElevatorUpgradeCost { get; init; }

    /// <summary>Passengers a car carries on each trip at the start, the most it can carry, and the price of one more.</summary>
    public required int StartingElevatorCapacity { get; init; }
    public required int MaxElevatorCapacity { get; init; }
    public required long ElevatorCapacityUpgradeCost { get; init; }

    /// <summary>Cars at the start, the most the shaft can run, and the price of one more.</summary>
    public required int StartingElevatorCars { get; init; }
    public required int MaxElevatorCars { get; init; }
    public required long ElevatorCarCost { get; init; }
    public required long RestockCost { get; init; }
    public required int StartingSatisfaction { get; init; }
    public required int ArrivalChancePercent { get; init; }
    public required long RentPerResident { get; init; }
    public required int RentSatisfactionThreshold { get; init; }
    public required int LeaveSatisfactionThreshold { get; init; }
    public required int CommuteGain { get; init; }
    public required int CommuteLoss { get; init; }
    public required int JobSatisfactionGain { get; init; }
    public required long OfficeIncomePerJob { get; init; }
    public required IReadOnlyDictionary<string, FloorSpec> Floors { get; init; }

    /// <summary>Coins a day for each elevator speed tier. The car costs its tier times this, every day.</summary>
    public required long ElevatorRunningCostPerSpeed { get; init; }

    /// <summary>Satisfaction each resident loses on a day when upkeep could not be paid in full.</summary>
    public required int UnpaidSatisfactionLoss { get; init; }

    /// <summary>
    /// The rent levels the player can choose (brief 6.2, 6.4). Each sets rent as a percentage of rentPerResident and
    /// moves every resident's satisfaction by a fixed amount each day.
    /// </summary>
    public required IReadOnlyList<RentLevel> RentLevels { get; init; }

    /// <summary>The level a new tower starts at, an index into RentLevels.</summary>
    public required int StartingRentLevel { get; init; }

    /// <summary>
    /// Landmarks are the tower's late-game coin sink. The next one costs the base price times the number already built,
    /// up to MaxLandmarks, and each built landmark adds LandmarkSatisfaction to every resident each day.
    /// </summary>
    public required long LandmarkBaseCost { get; init; }
    public required int MaxLandmarks { get; init; }
    public required int LandmarkSatisfaction { get; init; }

    /// <summary>Upkeep each built landmark costs every day, so a larger collection drains more income.</summary>
    public required int LandmarkUpkeep { get; init; }

    /// <summary>
    /// Residents per price step. The price rises by one base price for every full step of residents above the first,
    /// so the sink tracks the population that earns the income. Floors do not move it, because a tower can build
    /// floors without residents. A tower under one step pays the base price.
    /// </summary>
    public required int LandmarkResidentsPerStep { get; init; }

    /// <summary>Price of the next landmark when `built` are standing and the tower holds `residents` residents.</summary>
    public long LandmarkCost(int built, int residents) =>
        LandmarkBaseCost * (built + 1) * Math.Max(1, residents / LandmarkResidentsPerStep);

    /// <summary>Rent a resident pays a day at a rent level. Exact, because FromJson rejects levels that do not divide evenly.</summary>
    public long RentFor(int level) => RentPerResident * RentLevels[level].Percent / 100;

    /// <summary>Shop types from data/shops. Filled by ContentLoader, which reads one file per type.</summary>
    public IReadOnlyDictionary<string, ShopSpec> Shops { get; init; } = new Dictionary<string, ShopSpec>(StringComparer.Ordinal);

    /// <summary>The hive network shape and learning numbers from data/hive. Filled by ContentLoader.</summary>
    public HiveSpec? Hive { get; init; }

    /// <summary>The hive spec, which must have been loaded. Fails loudly rather than running a tower without a hive.</summary>
    public HiveSpec RequireHive() =>
        Hive ?? throw new InvalidOperationException("the balance has no hive spec; load it with ContentLoader");

    public sealed record FloorSpec(long Cost, int Capacity, int Jobs, long Upkeep);

    /// <summary>A rent level: rent as a whole percentage of the base rent, and the satisfaction change each day.</summary>
    public sealed record RentLevel(int Percent, int Satisfaction);

    public static Balance FromJson(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var r = doc.RootElement;

        int schema = JsonFields.Int(r, "schemaVersion");
        if (schema != SupportedSchemaVersion)
            throw new InvalidDataException($"balance schemaVersion {schema} is not supported");

        var floors = new Dictionary<string, FloorSpec>(StringComparer.Ordinal);
        foreach (var prop in JsonFields.Obj(r, "floors").EnumerateObject())
        {
            floors[prop.Name] = new FloorSpec(
                JsonFields.Long(prop.Value, "cost"),
                JsonFields.Int(prop.Value, "capacity"),
                JsonFields.Int(prop.Value, "jobs"),
                JsonFields.Long(prop.Value, "upkeep"));
        }

        var rentLevels = new List<RentLevel>();
        foreach (var e in JsonFields.Array(r, "rentLevels").EnumerateArray())
        {
            rentLevels.Add(new RentLevel(JsonFields.Int(e, "percent"), JsonFields.Int(e, "satisfaction")));
        }
        if (rentLevels.Count == 0)
            throw new InvalidDataException("rentLevels must list at least one level");
        long basePerResident = JsonFields.Long(r, "rentPerResident");
        foreach (var level in rentLevels)
        {
            if (level.Percent <= 0)
                throw new InvalidDataException("every rent level percent must be positive");
            if (basePerResident * level.Percent % 100 != 0)
                throw new InvalidDataException($"rent level {level.Percent}% of {basePerResident} is not a whole number of coins");
        }
        foreach (var (name, start, max) in new[]
        {
            ("elevatorCapacity", JsonFields.Int(r, "startingElevatorCapacity"), JsonFields.Int(r, "maxElevatorCapacity")),
            ("elevatorCars", JsonFields.Int(r, "startingElevatorCars"), JsonFields.Int(r, "maxElevatorCars")),
        })
        {
            if (start < 1 || max < start)
                throw new InvalidDataException($"{name}: the starting value must be at least 1 and no more than the maximum");
        }
        if (JsonFields.Int(r, "maxLandmarks") < 0 || JsonFields.Int(r, "landmarkSatisfaction") < 0
            || JsonFields.Int(r, "landmarkUpkeep") < 0)
            throw new InvalidDataException("maxLandmarks, landmarkSatisfaction and landmarkUpkeep must not be negative");
        if (JsonFields.Int(r, "landmarkResidentsPerStep") < 1)
            throw new InvalidDataException("landmarkResidentsPerStep must be at least 1");
        int startingRentLevel = JsonFields.Int(r, "startingRentLevel");
        if (startingRentLevel < 0 || startingRentLevel >= rentLevels.Count)
            throw new InvalidDataException("startingRentLevel must index rentLevels");

        return new Balance
        {
            StartingCoins = JsonFields.Long(r, "startingCoins"),
            StartingElevatorSpeed = JsonFields.Int(r, "startingElevatorSpeed"),
            MaxElevatorSpeed = JsonFields.Int(r, "maxElevatorSpeed"),
            ElevatorUpgradeCost = JsonFields.Long(r, "elevatorUpgradeCost"),
            StartingElevatorCapacity = JsonFields.Int(r, "startingElevatorCapacity"),
            MaxElevatorCapacity = JsonFields.Int(r, "maxElevatorCapacity"),
            ElevatorCapacityUpgradeCost = JsonFields.Long(r, "elevatorCapacityUpgradeCost"),
            StartingElevatorCars = JsonFields.Int(r, "startingElevatorCars"),
            MaxElevatorCars = JsonFields.Int(r, "maxElevatorCars"),
            ElevatorCarCost = JsonFields.Long(r, "elevatorCarCost"),
            RestockCost = JsonFields.Long(r, "restockCost"),
            StartingSatisfaction = JsonFields.Int(r, "startingSatisfaction"),
            ArrivalChancePercent = JsonFields.Int(r, "arrivalChancePercent"),
            RentPerResident = JsonFields.Long(r, "rentPerResident"),
            RentSatisfactionThreshold = JsonFields.Int(r, "rentSatisfactionThreshold"),
            LeaveSatisfactionThreshold = JsonFields.Int(r, "leaveSatisfactionThreshold"),
            CommuteGain = JsonFields.Int(r, "commuteGain"),
            CommuteLoss = JsonFields.Int(r, "commuteLoss"),
            JobSatisfactionGain = JsonFields.Int(r, "jobSatisfactionGain"),
            OfficeIncomePerJob = JsonFields.Long(r, "officeIncomePerJob"),
            Floors = floors,
            ElevatorRunningCostPerSpeed = JsonFields.Long(r, "elevatorRunningCostPerSpeed"),
            UnpaidSatisfactionLoss = JsonFields.Int(r, "unpaidSatisfactionLoss"),
            RentLevels = rentLevels,
            StartingRentLevel = startingRentLevel,
            LandmarkBaseCost = JsonFields.Long(r, "landmarkBaseCost"),
            MaxLandmarks = JsonFields.Int(r, "maxLandmarks"),
            LandmarkSatisfaction = JsonFields.Int(r, "landmarkSatisfaction"),
            LandmarkUpkeep = JsonFields.Int(r, "landmarkUpkeep"),
            LandmarkResidentsPerStep = JsonFields.Int(r, "landmarkResidentsPerStep"),
        };
    }
}
