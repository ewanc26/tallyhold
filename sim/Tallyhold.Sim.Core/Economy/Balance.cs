using System.Text.Json;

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
    public required int StartingSatisfaction { get; init; }
    public required int ArrivalChancePercent { get; init; }
    public required long RentPerResident { get; init; }
    public required int RentSatisfactionThreshold { get; init; }
    public required int LeaveSatisfactionThreshold { get; init; }
    public required int CommuteGain { get; init; }
    public required int CommuteLoss { get; init; }
    public required IReadOnlyDictionary<string, FloorSpec> Floors { get; init; }

    public sealed record FloorSpec(long Cost, int Capacity);

    public static Balance FromJson(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var r = doc.RootElement;

        int schema = Int(r, "schemaVersion");
        if (schema != SupportedSchemaVersion)
            throw new InvalidDataException($"balance schemaVersion {schema} is not supported");

        var floors = new Dictionary<string, FloorSpec>(StringComparer.Ordinal);
        foreach (var prop in Obj(r, "floors").EnumerateObject())
        {
            floors[prop.Name] = new FloorSpec(Long(prop.Value, "cost"), Int(prop.Value, "capacity"));
        }

        return new Balance
        {
            StartingCoins = Long(r, "startingCoins"),
            StartingElevatorSpeed = Int(r, "startingElevatorSpeed"),
            MaxElevatorSpeed = Int(r, "maxElevatorSpeed"),
            ElevatorUpgradeCost = Long(r, "elevatorUpgradeCost"),
            StartingSatisfaction = Int(r, "startingSatisfaction"),
            ArrivalChancePercent = Int(r, "arrivalChancePercent"),
            RentPerResident = Long(r, "rentPerResident"),
            RentSatisfactionThreshold = Int(r, "rentSatisfactionThreshold"),
            LeaveSatisfactionThreshold = Int(r, "leaveSatisfactionThreshold"),
            CommuteGain = Int(r, "commuteGain"),
            CommuteLoss = Int(r, "commuteLoss"),
            Floors = floors,
        };
    }

    private static JsonElement Obj(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || v.ValueKind != JsonValueKind.Object)
            throw new InvalidDataException($"balance field '{name}' must be an object");
        return v;
    }

    private static int Int(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || !v.TryGetInt32(out int i))
            throw new InvalidDataException($"balance field '{name}' must be an integer");
        return i;
    }

    private static long Long(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || !v.TryGetInt64(out long i))
            throw new InvalidDataException($"balance field '{name}' must be an integer");
        return i;
    }
}
