using System.Text.Json;

namespace Tallyhold.Sim.Core.Data;

/// <summary>
/// Typed readers for data files. Every number must be a JSON integer; anything else is a load error,
/// so a bad value fails at load time rather than on the day it is used.
/// </summary>
public static class JsonFields
{
    public static JsonElement Obj(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || v.ValueKind != JsonValueKind.Object)
            throw new InvalidDataException($"field '{name}' must be an object");
        return v;
    }

    public static JsonElement Array(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || v.ValueKind != JsonValueKind.Array)
            throw new InvalidDataException($"field '{name}' must be an array");
        return v;
    }

    public static int Int(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || !v.TryGetInt32(out int i))
            throw new InvalidDataException($"field '{name}' must be an integer");
        return i;
    }

    public static long Long(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || !v.TryGetInt64(out long i))
            throw new InvalidDataException($"field '{name}' must be an integer");
        return i;
    }

    public static string Str(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || v.ValueKind != JsonValueKind.String || string.IsNullOrWhiteSpace(v.GetString()))
            throw new InvalidDataException($"field '{name}' must be a non-empty string");
        return v.GetString()!;
    }
}
