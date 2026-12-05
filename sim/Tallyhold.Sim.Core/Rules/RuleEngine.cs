using Tallyhold.Sim.Core.Events;
using Tallyhold.Sim.Core.Tower;

namespace Tallyhold.Sim.Core.Rules;

/// <summary>
/// Evaluates rules against queued events. Rules run in id order and events in queue order,
/// so the outcome is deterministic.
/// </summary>
public sealed class RuleEngine
{
    private readonly IReadOnlyList<RuleDef> _rules;

    private RuleEngine(IReadOnlyList<RuleDef> rules)
    {
        _rules = rules;
    }

    public IReadOnlyList<RuleDef> Rules => _rules;

    public static RuleEngine Load(IEnumerable<string> ruleJson)
    {
        var rules = ruleJson.Select(RuleParser.Parse).OrderBy(r => r.Id, StringComparer.Ordinal).ToList();
        var dupe = rules.GroupBy(r => r.Id, StringComparer.Ordinal).FirstOrDefault(g => g.Count() > 1);
        if (dupe is not null) throw new InvalidDataException($"duplicate rule id '{dupe.Key}'");
        return new RuleEngine(rules);
    }

    /// <summary>Applies every matching rule for each event and returns one log line per firing.</summary>
    public IReadOnlyList<string> Dispatch(IReadOnlyList<SimEvent> events, TowerState state)
    {
        var log = new List<string>();
        foreach (var ev in events)
        {
            foreach (var rule in _rules)
            {
                if (rule.Trigger != ev.Type) continue;
                if (!rule.When.All(c => Holds(c, state))) continue;
                Apply(rule, state);
                log.Add(FormattableString.Invariant($"day {ev.Day}: {rule.Id} on {ev.Type}"));
            }
        }
        return log;
    }

    private static bool Holds(Condition c, TowerState s)
    {
        long left = Value(c.Left, s);
        long right = c.Right.Name is null ? c.Right.Literal : Value(c.Right.Name, s);
        return c.Op switch
        {
            "gt" => left > right,
            "ge" => left >= right,
            "lt" => left < right,
            "le" => left <= right,
            "eq" => left == right,
            _ => throw new InvalidOperationException($"unknown op {c.Op}"),
        };
    }

    private static long Value(string name, TowerState s) => name switch
    {
        "residents.count" => s.Residents.Count,
        "floors.count" => s.Floors.Count,
        "elevator.speed" => s.Elevator.Speed,
        "coins" => s.Wallet.Coins,
        _ => throw new InvalidOperationException($"unknown value {name}"),
    };

    private static void Apply(RuleDef rule, TowerState s)
    {
        foreach (var effect in rule.Then)
        {
            switch (effect.Target)
            {
                case "residents.satisfaction":
                    foreach (var r in s.Residents) r.Satisfaction.Add((int)effect.Amount);
                    break;
                case "coins":
                    s.Wallet.Adjust(effect.Amount);
                    break;
                default:
                    throw new InvalidOperationException($"unknown target {effect.Target}");
            }
        }
    }
}
