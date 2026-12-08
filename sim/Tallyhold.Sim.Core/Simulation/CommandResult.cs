namespace Tallyhold.Sim.Core.Simulation;

/// <summary>Stable reason codes. The front-end shows these, and tests assert them.</summary>
public static class ReasonCodes
{
    public const string Ok = "ok";
    public const string UnknownFloorKind = "unknown_floor_kind";
    public const string InsufficientCoins = "insufficient_coins";
    public const string ElevatorAtMaxSpeed = "elevator_at_max_speed";
    public const string UnknownFloor = "unknown_floor";
    public const string NotAShop = "not_a_shop";
    public const string NotAnOffice = "not_an_office";
    public const string NoOpenJobs = "no_open_jobs";
    public const string NoUnemployedResidents = "no_unemployed_residents";
    public const string InvalidRentLevel = "invalid_rent_level";
    public const string ElevatorAtMaxCapacity = "elevator_at_max_capacity";
    public const string ElevatorAtMaxCars = "elevator_at_max_cars";
    public const string LandmarkAtMax = "landmark_at_max";
}

/// <summary>The result of a player command: accepted, or rejected with a reason code.</summary>
public sealed record CommandResult(bool Accepted, string Reason)
{
    public static CommandResult Ok() => new(true, ReasonCodes.Ok);
    public static CommandResult Reject(string reason) => new(false, reason);
}
