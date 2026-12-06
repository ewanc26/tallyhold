using System.Text.Json;
using System.Text.Json.Nodes;
using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Rules;

namespace Tallyhold.Sim.Core.Persistence;

/// <summary>The result of an edit. Json is the edited save text when Accepted is true.</summary>
public sealed record EditResult(bool Accepted, string Reason, string Detail, bool Unsafe, string? Json);

/// <summary>
/// Applies a typed edit document to a save (brief 7.5). Every edit is integer-only and in the 0 to 100 range;
/// the result is read back through SaveReader, which applies the same range and reference checks as a load, and
/// then written with a fresh hash and the edited tag. An unsafe edit skips that check for testing broken states;
/// the caller logs it.
///
/// Patch schema version 1, every field optional:
///   coins, day, elevatorSpeed,
///   residents: [{id, satisfaction?, home?, job?}]   (job null clears it)
///   floors: [{id, stock?, demand?}]                  (shops only)
///   hive: {hiddenWeights?, outputWeights?, shopWeights?, jobWeights?}
/// </summary>
public static class SaveEditor
{
    public const int SchemaVersion = 1;

    private static readonly HashSet<string> RootFields = new(StringComparer.Ordinal)
        { "schemaVersion", "coins", "day", "elevatorSpeed", "residents", "floors", "hive" };
    private static readonly HashSet<string> ResidentFields = new(StringComparer.Ordinal)
        { "id", "satisfaction", "home", "job" };
    private static readonly HashSet<string> FloorFields = new(StringComparer.Ordinal)
        { "id", "stock", "demand" };
    private static readonly HashSet<string> HiveFields = new(StringComparer.Ordinal)
        { "hiddenWeights", "outputWeights", "shopWeights", "jobWeights" };

    public static EditResult Apply(string saveText, string patchText, Balance balance, RuleEngine rules,
        bool validate)
    {
        JsonObject? root;
        try
        {
            root = JsonNode.Parse(saveText) as JsonObject;
        }
        catch (JsonException e)
        {
            return Reject(SaveFormat.Reasons.Unreadable, e.Message, validate);
        }
        if (root is null) return Reject(SaveFormat.Reasons.Invalid, "the save must be a JSON object", validate);

        JsonDocument patch;
        try
        {
            patch = JsonDocument.Parse(patchText);
        }
        catch (JsonException e)
        {
            return Reject(SaveFormat.Reasons.Unreadable, e.Message, validate);
        }

        using (patch)
        {
            var applied = ApplyPatch(root, patch.RootElement, balance, validate);
            if (applied is not null) return Reject(SaveFormat.Reasons.Invalid, applied, validate);
        }

        root["edited"] = true;
        if (!validate)
            return new EditResult(true, SaveFormat.Reasons.Ok, string.Empty, true, root.ToJsonString() + "\n");

        var loaded = SaveReader.Read(root.ToJsonString(), balance, rules, checkHash: false);
        if (!loaded.Accepted) return new EditResult(false, loaded.Reason, loaded.Detail, false, null);

        loaded.Game!.State.Edited = true;
        return new EditResult(true, SaveFormat.Reasons.Ok, string.Empty, false, SaveFormat.Write(loaded.Game));
    }

    /// <summary>Appends an unsafe edit to a log beside the save. Returns false if the log cannot be written.</summary>
    public static bool LogUnsafe(string logPath, string detail)
    {
        try
        {
            File.AppendAllText(logPath,
                $"{DateTime.UtcNow:O} unsafe save edit: {detail}{Environment.NewLine}");
            return true;
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return false;
        }
    }

    /// <summary>Returns an error message, or null when the patch is valid and applied.</summary>
    private static string? ApplyPatch(JsonObject root, JsonElement patch, Balance balance, bool validate)
    {
        if (patch.ValueKind != JsonValueKind.Object) return "the patch must be a JSON object";
        foreach (var field in patch.EnumerateObject())
            if (!RootFields.Contains(field.Name)) return $"unknown patch field '{field.Name}'";

        if (!patch.TryGetProperty("schemaVersion", out var schema) || !schema.TryGetInt32(out int version)
            || version != SchemaVersion)
            return $"'schemaVersion' must be the integer {SchemaVersion}";

        if (patch.TryGetProperty("coins", out var coins))
        {
            if (!coins.TryGetInt64(out long value) || (validate && value < 0))
                return "'coins' must be an integer from 0 to the largest long";
            root["coins"] = value;
        }
        if (patch.TryGetProperty("day", out var day))
        {
            if (!day.TryGetInt32(out int value) || (validate && value < 0))
                return "'day' must be an integer from 0 to the largest int";
            root["day"] = value;
        }
        if (patch.TryGetProperty("elevatorSpeed", out var speed))
        {
            if (!speed.TryGetInt32(out int value)
                || (validate && (value < 1 || value > balance.MaxElevatorSpeed)))
                return $"'elevatorSpeed' must be an integer from 1 to {balance.MaxElevatorSpeed}";
            root["elevatorSpeed"] = value;
        }

        if (patch.TryGetProperty("residents", out var residents))
        {
            if (residents.ValueKind != JsonValueKind.Array) return "'residents' must be a list";
            foreach (var item in residents.EnumerateArray())
            {
                var error = ApplyResident(root, item, validate);
                if (error is not null) return error;
            }
        }

        if (patch.TryGetProperty("floors", out var floors))
        {
            if (floors.ValueKind != JsonValueKind.Array) return "'floors' must be a list";
            foreach (var item in floors.EnumerateArray())
            {
                var error = ApplyFloor(root, item, validate);
                if (error is not null) return error;
            }
        }

        if (patch.TryGetProperty("hive", out var hive))
        {
            if (hive.ValueKind != JsonValueKind.Object) return "'hive' must be an object";
            foreach (var field in hive.EnumerateObject())
                if (!HiveFields.Contains(field.Name)) return $"unknown hive field '{field.Name}'";
            foreach (var name in new[] { "hiddenWeights", "outputWeights", "shopWeights", "jobWeights" })
            {
                var error = ApplyWeights(root, hive, name);
                if (error is not null) return error;
            }
        }

        return null;
    }

    private static string? ApplyResident(JsonObject root, JsonElement item, bool validate)
    {
        if (item.ValueKind != JsonValueKind.Object) return "each resident edit must be an object";
        foreach (var field in item.EnumerateObject())
            if (!ResidentFields.Contains(field.Name)) return $"unknown resident field '{field.Name}'";

        int id = RequiredInt(item, "id", 1, int.MaxValue);
        if (id < 1) return "'id' must be an integer from 1 to the largest int";
        var target = FindById(root["residents"] as JsonArray, id);
        if (target is null) return $"resident {id} does not exist";

        if (item.TryGetProperty("satisfaction", out var satisfaction))
        {
            if (!satisfaction.TryGetInt32(out int value) || (validate && (value < 0 || value > 100)))
                return "'satisfaction' must be an integer from 0 to 100";
            target["satisfaction"] = value;
        }
        if (item.TryGetProperty("home", out var home))
        {
            if (!home.TryGetInt32(out int value) || (validate && value < 1))
                return "'home' must be an integer from 1 to the largest int";
            target["home"] = value;
        }
        if (item.TryGetProperty("job", out var job))
        {
            if (job.ValueKind == JsonValueKind.Null)
            {
                target["job"] = null;
            }
            else
            {
                if (!job.TryGetInt32(out int value) || value < 1)
                    return "'job' must be a floor id or null";
                target["job"] = value;
            }
        }
        return null;
    }

    private static string? ApplyFloor(JsonObject root, JsonElement item, bool validate)
    {
        if (item.ValueKind != JsonValueKind.Object) return "each floor edit must be an object";
        foreach (var field in item.EnumerateObject())
            if (!FloorFields.Contains(field.Name)) return $"unknown floor field '{field.Name}'";

        int id = RequiredInt(item, "id", 1, int.MaxValue);
        if (id < 1) return "'id' must be an integer from 1 to the largest int";
        var target = FindById(root["floors"] as JsonArray, id);
        if (target is null) return $"floor {id} does not exist";
        if (validate && !target.ContainsKey("stock")) return $"floor {id} is not a shop";

        foreach (var name in new[] { "stock", "demand" })
        {
            if (!item.TryGetProperty(name, out var field)) continue;
            if (!field.TryGetInt32(out int value) || (validate && (value < 0 || value > 100)))
                return $"'{name}' must be an integer from 0 to 100";
            target[name] = value;
        }
        return null;
    }

    private static string? ApplyWeights(JsonObject root, JsonElement hive, string name)
    {
        if (!hive.TryGetProperty(name, out var list)) return null;
        if (list.ValueKind != JsonValueKind.Array) return $"'{name}' must be a list of integers";

        var weights = new JsonArray();
        foreach (var value in list.EnumerateArray())
        {
            if (!value.TryGetInt32(out int weight)) return $"'{name}' must hold integers";
            weights.Add(weight);
        }
        if (root["hive"] is not JsonObject target) return "'hive' must already be an object in the save";
        target[name] = weights;
        return null;
    }

    private static JsonObject? FindById(JsonArray? items, int id)
    {
        if (items is null) return null;
        foreach (var node in items)
        {
            if (node is JsonObject obj && obj["id"] is JsonValue value && value.TryGetValue<int>(out int found)
                && found == id)
                return obj;
        }
        return null;
    }

    private static int RequiredInt(JsonElement obj, string name, int min, int max)
    {
        if (!obj.TryGetProperty(name, out var value) || !value.TryGetInt32(out int found)
            || found < min || found > max)
            return min - 1;
        return found;
    }

    private static EditResult Reject(string reason, string detail, bool validate) =>
        new(false, reason, detail, !validate, null);
}
