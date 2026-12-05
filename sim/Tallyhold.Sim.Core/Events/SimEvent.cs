namespace Tallyhold.Sim.Core.Events;

/// <summary>An event raised by a player command or by the day scheduler. Rules react to these.</summary>
public sealed record SimEvent(string Type, int Day);
