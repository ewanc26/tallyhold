namespace Tallyhold.Sim.Core.Time;

/// <summary>What happened during one resolved day. Sent to the front-end once per day.</summary>
public sealed record DayReport(
    int Day,
    int ElevatorTrips,
    int Arrivals,
    int Departures,
    long Income,
    IReadOnlyList<string> RuleFirings);
