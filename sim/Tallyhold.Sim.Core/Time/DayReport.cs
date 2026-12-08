using Tallyhold.Sim.Core.Events;

namespace Tallyhold.Sim.Core.Time;

/// <summary>
/// What happened during one resolved day. Sent to the front-end once per day. Events are the queue the rules ran
/// on, kept so the debug diagnostics can show the event log for every day.
/// </summary>
public sealed record DayReport(
    int Day,
    int ElevatorTrips,
    int Arrivals,
    int Departures,
    long Income,
    long Expenses,
    long Shortfall,
    int ResidentsWithoutRent,
    IReadOnlyList<string> RuleFirings,
    IReadOnlyList<SimEvent> Events);
