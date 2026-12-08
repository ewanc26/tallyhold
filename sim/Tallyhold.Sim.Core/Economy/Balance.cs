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

    /// <summary>Coins a day for each shop, whatever its type. Floors of a kind pay the upkeep in their FloorSpec.</summary>
    public required long ShopUpkeep { get; init; }

    /// <summary>Satisfaction each resident loses on a day when upkeep could not be paid in full.</summary>
    public required int UnpaidSatisfactionLoss { get; init; }

    /// <summary>Shop types from data/shops. Filled by ContentLoader, which reads one file per type.</summary>
    public IReadOnlyDictionary<string, ShopSpec> Shops { get; init; } = new Dictionary<string, ShopSpec>(StringComparer.Ordinal);

    /// <summary>The hive network shape and learning numbers from data/hive. Filled by ContentLoader.</summary>
    public HiveSpec? Hive { get; init; }

    /// <summary>The hive spec, which must have been loaded. Fails loudly rather than running a tower without a hive.</summary>
    public HiveSpec RequireHive() =>
        Hive ?? throw new InvalidOperationException("the balance has no hive spec; load it with ContentLoader");

    public sealed record FloorSpec(long Cost, int Capacity, int Jobs, long Upkeep);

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

        return new Balance
        {
            StartingCoins = JsonFields.Long(r, "startingCoins"),
            StartingElevatorSpeed = JsonFields.Int(r, "startingElevatorSpeed"),
            MaxElevatorSpeed = JsonFields.Int(r, "maxElevatorSpeed"),
            ElevatorUpgradeCost = JsonFields.Long(r, "elevatorUpgradeCost"),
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
            ShopUpkeep = JsonFields.Long(r, "shopUpkeep"),
            UnpaidSatisfactionLoss = JsonFields.Int(r, "unpaidSatisfactionLoss"),
        };
    }
}
