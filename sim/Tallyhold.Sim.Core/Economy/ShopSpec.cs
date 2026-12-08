using System.Text.Json;
using Tallyhold.Sim.Core.Data;

namespace Tallyhold.Sim.Core.Economy;

/// <summary>
/// A shop type, read from data/shops/&lt;id&gt;.json. Every value is a whole number.
/// Demand and stock are 0 to 100 gauges; see brief section 6.5.
/// </summary>
public sealed record ShopSpec(
    string Id,
    long Cost,
    int StartingStock,
    int StartingDemand,
    int DemandGainPerResident,
    int DemandDecayPerDay,
    int OutOfStockDemandDrop,
    int DemandPerUnit,
    long PricePerUnit,
    int RestockAmount,
    int NearbyFloorRange,
    int OutOfStockSatisfactionLoss,
    long Upkeep)
{
    public const int SupportedSchemaVersion = 1;

    public static ShopSpec FromJson(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var r = doc.RootElement;

        int schema = JsonFields.Int(r, "schemaVersion");
        if (schema != SupportedSchemaVersion)
            throw new InvalidDataException($"shop schemaVersion {schema} is not supported");

        var spec = new ShopSpec(
            JsonFields.Str(r, "id"),
            JsonFields.Long(r, "cost"),
            JsonFields.Int(r, "startingStock"),
            JsonFields.Int(r, "startingDemand"),
            JsonFields.Int(r, "demandGainPerResident"),
            JsonFields.Int(r, "demandDecayPerDay"),
            JsonFields.Int(r, "outOfStockDemandDrop"),
            JsonFields.Int(r, "demandPerUnit"),
            JsonFields.Long(r, "pricePerUnit"),
            JsonFields.Int(r, "restockAmount"),
            JsonFields.Int(r, "nearbyFloorRange"),
            JsonFields.Int(r, "outOfStockSatisfactionLoss"),
            JsonFields.Long(r, "upkeep"));

        if (spec.Upkeep < 0)
            throw new InvalidDataException($"shop '{spec.Id}': upkeep must not be negative");

        if (spec.DemandPerUnit <= 0)
            throw new InvalidDataException($"shop '{spec.Id}': demandPerUnit must be positive");
        return spec;
    }
}
