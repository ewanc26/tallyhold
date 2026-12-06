using System;
using Godot;
using GArray = Godot.Collections.Array;
using GDict = Godot.Collections.Dictionary;
using CoreSimulation = Tallyhold.Sim.Core.Simulation.Simulation;
using Tallyhold.Sim.Core.Data;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Simulation;
using Tallyhold.Sim.Core.Time;

namespace Tallyhold.Bridge;

/// <summary>
/// The only Godot-facing entry point into the simulation. Commands return plain dictionaries.
/// EndDay sends one batched payload per day through the day_resolved signal.
/// </summary>
public partial class SimCore : Node
{
    [Signal]
    public delegate void DayResolvedEventHandler(GDict payload);

    private CoreSimulation? _sim;

    public void NewGame(long seed)
    {
        var (balance, rules) = ContentLoader.Load(DataDirectory());
        _sim = new CoreSimulation((ulong)seed, balance, rules);
    }

    public GDict PlaceFloor(string kind) => ToDict(Sim().PlaceFloor(kind));

    public GDict UpgradeElevator() => ToDict(Sim().UpgradeElevator());

    public GDict RestockShop(long floorId) => ToDict(Sim().RestockShop((int)floorId));

    public GDict StaffOffice(long floorId) => ToDict(Sim().StaffOffice((int)floorId));

    public void EndDay()
    {
        var sim = Sim();
        DayReport report = sim.EndDay();
        var payload = new GDict
        {
            ["day"] = report.Day,
            ["report"] = ReportToDict(report),
            ["snapshot"] = SnapshotToDict(sim.Snapshot()),
        };
        EmitSignal(SignalName.DayResolved, payload);
    }

    public GDict Snapshot() => SnapshotToDict(Sim().Snapshot());

    /// <summary>Writes the current game to path (a res:// or user:// path, or a plain file path). Returns {accepted, reason}.</summary>
    public GDict SaveGame(string path) => ToDict(SaveStore.Write(GlobalPath(path), Sim()));

    /// <summary>
    /// Replaces the current game with the save at path, falling back to its backup. Returns {accepted, reason,
    /// source, detail}; source is "main" or "backup", and detail says why the main save was rejected.
    /// </summary>
    public GDict LoadGame(string path)
    {
        var (balance, rules) = ContentLoader.Load(DataDirectory());
        var result = SaveStore.Load(GlobalPath(path), balance, rules);
        if (result.Accepted) _sim = result.Game;
        return new GDict
        {
            ["accepted"] = result.Accepted,
            ["reason"] = result.Reason,
            ["source"] = result.Source,
            ["detail"] = result.Detail,
        };
    }

    private CoreSimulation Sim() => _sim ?? throw new InvalidOperationException("call NewGame first");

    // Spike only: data lives in the repo root, outside the Godot project. Exported builds must copy it in.
    private static string DataDirectory() => ProjectSettings.GlobalizePath("res://") + "/../data";

    private static string GlobalPath(string path) =>
        path.StartsWith("user://", StringComparison.Ordinal) || path.StartsWith("res://", StringComparison.Ordinal)
            ? ProjectSettings.GlobalizePath(path)
            : path;

    private static GDict ToDict(CommandResult r) => new()
    {
        ["accepted"] = r.Accepted,
        ["reason"] = r.Reason,
    };

    private static GDict ReportToDict(DayReport r)
    {
        var firings = new GArray();
        foreach (var f in r.RuleFirings) firings.Add(f);
        return new GDict
        {
            ["elevator_trips"] = r.ElevatorTrips,
            ["arrivals"] = r.Arrivals,
            ["departures"] = r.Departures,
            ["income"] = r.Income,
            ["rule_firings"] = firings,
        };
    }

    private static GDict SnapshotToDict(TowerSnapshot s)
    {
        var floors = new GArray();
        foreach (var f in s.Floors)
        {
            floors.Add(new GDict
            {
                ["id"] = f.Id,
                ["kind"] = f.Kind,
                ["capacity"] = f.Capacity,
                ["occupants"] = f.Occupants,
                ["stock"] = f.Stock,
                ["demand"] = f.Demand,
                ["jobs"] = f.Jobs,
                ["filled"] = f.Filled,
                ["is_shop"] = f.IsShop,
                ["is_office"] = f.IsOffice,
            });
        }

        var residents = new GArray();
        foreach (var r in s.Residents)
        {
            residents.Add(new GDict
            {
                ["id"] = r.Id,
                ["home_floor_id"] = r.HomeFloorId,
                ["satisfaction"] = r.Satisfaction,
                ["job_floor_id"] = r.JobFloorId ?? -1,
            });
        }

        return new GDict
        {
            ["day"] = s.Day,
            ["coins"] = s.Coins,
            ["elevator_speed"] = s.ElevatorSpeed,
            ["floors"] = floors,
            ["residents"] = residents,
            ["state_hash"] = s.StateHash,
        };
    }
}
