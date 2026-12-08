using System.Text.Json;

namespace Tallyhold.Sim.Core.Rules;

/// <summary>Parses one rule file and checks every name, so a typo fails at load time, not on the day it fires.</summary>
public static class RuleParser
{
    public static readonly IReadOnlySet<string> Triggers = new HashSet<string>(StringComparer.Ordinal)
    {
        "day_started", "floor_built", "elevator_upgraded",
        "shop_opened", "floor_restocked", "office_staffed",
    };

    public static readonly IReadOnlySet<string> Values = new HashSet<string>(StringComparer.Ordinal)
    {
        "residents.count", "floors.count", "elevator.speed", "elevator.daily_capacity", "coins",
        "shops.count", "shops.out_of_stock", "jobs.filled",
    };

    public static readonly IReadOnlySet<string> Targets = new HashSet<string>(StringComparer.Ordinal)
    {
        "residents.satisfaction", "coins", "shops.demand", "shops.stock",
    };

    private static readonly IReadOnlySet<string> Ops = new HashSet<string>(StringComparer.Ordinal)
    {
        "gt", "ge", "lt", "le", "eq",
    };

    public static RuleDef Parse(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var r = doc.RootElement;

        string id = Str(r, "id");
        string trigger = Str(r, "trigger");
        if (!Triggers.Contains(trigger))
            throw new InvalidDataException($"rule '{id}': unknown trigger '{trigger}'");

        var when = new List<Condition>();
        if (r.TryGetProperty("when", out var whenEl))
        {
            foreach (var c in whenEl.EnumerateArray())
            {
                string left = Str(c, "left");
                string op = Str(c, "op");
                if (!Values.Contains(left)) throw new InvalidDataException($"rule '{id}': unknown value '{left}'");
                if (!Ops.Contains(op)) throw new InvalidDataException($"rule '{id}': unknown op '{op}'");
                when.Add(new Condition(left, op, ParseOperand(id, c.GetProperty("right"))));
            }
        }

        var then = new List<Effect>();
        foreach (var e in r.GetProperty("then").EnumerateArray())
        {
            string target = Str(e, "target");
            if (!Targets.Contains(target)) throw new InvalidDataException($"rule '{id}': unknown target '{target}'");
            if (!e.GetProperty("add").TryGetInt64(out long amount))
                throw new InvalidDataException($"rule '{id}': 'add' must be an integer");
            then.Add(new Effect(target, amount));
        }
        if (then.Count == 0) throw new InvalidDataException($"rule '{id}': 'then' is empty");

        return new RuleDef(id, trigger, when, then);
    }

    private static Operand ParseOperand(string id, JsonElement e)
    {
        if (e.ValueKind == JsonValueKind.String)
        {
            string name = e.GetString()!;
            if (!Values.Contains(name)) throw new InvalidDataException($"rule '{id}': unknown value '{name}'");
            return new Operand(name, 0);
        }
        if (e.TryGetInt64(out long literal)) return new Operand(null, literal);
        throw new InvalidDataException($"rule '{id}': 'right' must be an integer or a value name");
    }

    private static string Str(JsonElement e, string name)
    {
        if (!e.TryGetProperty(name, out var v) || v.ValueKind != JsonValueKind.String || string.IsNullOrWhiteSpace(v.GetString()))
            throw new InvalidDataException($"rule field '{name}' must be a non-empty string");
        return v.GetString()!;
    }
}
