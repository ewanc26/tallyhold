namespace Tallyhold.Sim.Core.Rules;

/// <summary>A right-hand side that is either a named value or an integer literal.</summary>
public sealed record Operand(string? Name, long Literal);

/// <summary>One comparison: Left op Right, where Left is a named value.</summary>
public sealed record Condition(string Left, string Op, Operand Right);

/// <summary>One effect. Target is a named target and Amount is added to it.</summary>
public sealed record Effect(string Target, long Amount);

/// <summary>A data-driven reaction: when Trigger fires and all When conditions hold, apply Then.</summary>
public sealed record RuleDef(
    string Id,
    string Trigger,
    IReadOnlyList<Condition> When,
    IReadOnlyList<Effect> Then);
