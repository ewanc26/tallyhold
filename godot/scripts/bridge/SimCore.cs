using System;
using System.Collections.Generic;
using System.IO;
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

#if TALLYHOLD_DEBUG
    // Debug builds keep one record per resolved day, so the overlay can compare runs day by day.
    private readonly List<GDict> _debugDays = new();
#endif

    public void NewGame(long seed)
    {
        var (balance, rules) = ContentLoader.Load(DataDirectory());
        _sim = new CoreSimulation((ulong)seed, balance, rules);
#if TALLYHOLD_DEBUG
        _debugDays.Clear();
#endif
    }

    public GDict PlaceFloor(string kind) => ToDict(Sim().PlaceFloor(kind));

    public GDict UpgradeElevator() => ToDict(Sim().UpgradeElevator());

    public GDict SetRentLevel(long level) => ToDict(Sim().SetRentLevel((int)level));

    public GDict UpgradeElevatorCapacity() => ToDict(Sim().UpgradeElevatorCapacity());

    public GDict AddElevatorCar() => ToDict(Sim().AddElevatorCar());

    public GDict BuildLandmark() => ToDict(Sim().BuildLandmark());

    public GDict RestockShop(long floorId) => ToDict(Sim().RestockShop((int)floorId));

    public GDict StaffOffice() => ToDict(Sim().StaffOffice());

    public GDict StaffOfficeAt(long floorId) => ToDict(Sim().StaffOffice((int)floorId));

    public void EndDay()
    {
        var sim = Sim();
        DayReport report = sim.EndDay();
        var snapshot = sim.Snapshot();
        var payload = new GDict
        {
            ["day"] = report.Day,
            ["report"] = ReportToDict(report),
            ["snapshot"] = SnapshotToDict(snapshot),
        };
#if TALLYHOLD_DEBUG
        _debugDays.Add(DebugDay(report, snapshot));
#endif
        EmitSignal(SignalName.DayResolved, payload);
    }

    public GDict Snapshot() => SnapshotToDict(Sim().Snapshot());

    /// <summary>
    /// Writes the current game to path (a res:// or user:// path, or a plain file path). Returns {accepted, reason}.
    /// A debug build tags every save it writes as edited, and the tag stays through later saves (brief 7.5).
    /// </summary>
    public GDict SaveGame(string path)
    {
#if TALLYHOLD_DEBUG
        Sim().State.Edited = true;
#endif
        return ToDict(SaveStore.Write(GlobalPath(path), Sim()));
    }

    /// <summary>
    /// Replaces the current game with the save at path, falling back to its backup. Returns {accepted, reason,
    /// source, detail}; source is "main" or "backup", and detail says why the main save was rejected.
    /// </summary>
    public GDict LoadGame(string path)
    {
        var (balance, rules) = ContentLoader.Load(DataDirectory());
        var result = SaveStore.Load(GlobalPath(path), balance, rules);
        if (result.Accepted)
        {
            _sim = result.Game;
#if TALLYHOLD_DEBUG
            _debugDays.Clear();
#endif
        }
        return new GDict
        {
            ["accepted"] = result.Accepted,
            ["reason"] = result.Reason,
            ["source"] = result.Source,
            ["detail"] = result.Detail,
        };
    }

#if TALLYHOLD_DEBUG
    /// <summary>
    /// Read-only diagnostics for the debug overlay: the current state, every resolved day's hash and report, and
    /// the hive weights. Compiled out of release builds.
    /// </summary>
    public GDict Diagnostics()
    {
        var sim = Sim();
        var snapshot = sim.Snapshot();

        var residents = new GArray();
        for (int slot = 0; slot < snapshot.Residents.Count; slot++)
        {
            var r = snapshot.Residents[slot];
            residents.Add(new GDict
            {
                ["slot"] = slot,
                ["id"] = r.Id,
                ["home_floor_id"] = r.HomeFloorId,
                ["job_floor_id"] = r.JobFloorId ?? -1,
                ["satisfaction"] = r.Satisfaction,
            });
        }

        var shops = new GArray();
        var offices = new GArray();
        foreach (var f in snapshot.Floors)
        {
            if (f.IsShop)
                shops.Add(new GDict { ["id"] = f.Id, ["kind"] = f.Kind, ["stock"] = f.Stock, ["demand"] = f.Demand });
            if (f.IsOffice)
                offices.Add(new GDict { ["id"] = f.Id, ["kind"] = f.Kind, ["jobs"] = f.Jobs, ["filled"] = f.Filled });
        }

        var dayHashes = new GArray();
        var days = new GArray();
        foreach (var day in _debugDays)
        {
            dayHashes.Add(new GDict { ["day"] = day["day"], ["hash"] = day["hash"] });
            days.Add(day);
        }

        var hidden = new GArray();
        foreach (int weight in sim.State.Hive.HiddenWeights) hidden.Add(weight);
        var output = new GArray();
        foreach (int weight in sim.State.Hive.OutputWeights) output.Add(weight);
        var shopWeights = new GArray();
        foreach (int weight in sim.State.Hive.ShopWeights) shopWeights.Add(weight);
        var jobWeights = new GArray();
        foreach (int weight in sim.State.Hive.JobWeights) jobWeights.Add(weight);

        return new GDict
        {
            ["schema_version"] = 1,
            ["day"] = snapshot.Day,
            ["coins"] = snapshot.Coins,
            ["edited"] = sim.State.Edited,
            ["state_hash"] = snapshot.StateHash,
            ["elevator"] = new GDict
            {
                ["speed"] = snapshot.ElevatorSpeed,
                ["max_speed"] = sim.State.Elevator.MaxSpeed,
                ["trips_per_day"] = snapshot.ElevatorSpeed,
                ["residents"] = snapshot.Residents.Count,
            },
            ["residents"] = residents,
            ["shops"] = shops,
            ["offices"] = offices,
            ["day_hashes"] = dayHashes,
            ["days"] = days,
            ["hive"] = new GDict
            {
                ["hidden_weights"] = hidden,
                ["output_weights"] = output,
                ["shop_weights"] = shopWeights,
                ["job_weights"] = jobWeights,
            },
        };
    }

    /// <summary>
    /// Applies a typed edit patch to the save at path, writes it with a fresh hash and the edited tag, and
    /// replaces the current game with it. The save must already exist; the overlay saves the live game first.
    /// Returns {accepted, reason, detail, edited}. Compiled out of release builds.
    /// </summary>
    public GDict DebugSaveEdit(string patchJson, string path)
    {
        string full = GlobalPath(path);
        string saveText;
        try
        {
            saveText = File.ReadAllText(full);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return new GDict { ["accepted"] = false, ["reason"] = "io_error", ["detail"] = e.Message, ["edited"] = false };
        }

        var (balance, rules) = ContentLoader.Load(DataDirectory());
        var edit = SaveEditor.Apply(saveText, patchJson, balance, rules, validate: true);
        if (!edit.Accepted)
            return new GDict { ["accepted"] = false, ["reason"] = edit.Reason, ["detail"] = edit.Detail, ["edited"] = false };

        var write = SaveStore.WriteText(full, edit.Json!);
        if (!write.Accepted)
            return new GDict { ["accepted"] = false, ["reason"] = write.Reason, ["detail"] = string.Empty, ["edited"] = false };

        var loaded = SaveReader.Read(edit.Json!, balance, rules);
        if (!loaded.Accepted)
            return new GDict { ["accepted"] = false, ["reason"] = loaded.Reason, ["detail"] = loaded.Detail, ["edited"] = false };

        _sim = loaded.Game;
        _debugDays.Clear();
        return new GDict { ["accepted"] = true, ["reason"] = "ok", ["detail"] = string.Empty, ["edited"] = true };
    }

    private static GDict DebugDay(DayReport r, TowerSnapshot s)
    {
        var events = new GArray();
        foreach (var e in r.Events) events.Add(new GDict { ["type"] = e.Type, ["day"] = e.Day });
        var firings = new GArray();
        foreach (var f in r.RuleFirings) firings.Add(f);
        return new GDict
        {
            ["day"] = r.Day,
            ["hash"] = s.StateHash,
            ["arrivals"] = r.Arrivals,
            ["departures"] = r.Departures,
            ["income"] = r.Income,
            ["events"] = events,
            ["rule_firings"] = firings,
        };
    }
#endif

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
        var events = new GArray();
        foreach (var e in r.Events) events.Add(new GDict { ["type"] = e.Type, ["day"] = e.Day });
        return new GDict
        {
            ["elevator_trips"] = r.ElevatorTrips,
            ["arrivals"] = r.Arrivals,
            ["departures"] = r.Departures,
            ["income"] = r.Income,
            ["expenses"] = r.Expenses,
            ["shortfall"] = r.Shortfall,
            ["residents_without_rent"] = r.ResidentsWithoutRent,
            ["rule_firings"] = firings,
            ["events"] = events,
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
            ["costs"] = CostsToDict(s.Costs),
            ["upkeep_per_day"] = s.UpkeepPerDay,
            ["rent_level"] = s.RentLevel,
            ["elevator_capacity"] = s.ElevatorCapacity,
            ["elevator_cars"] = s.ElevatorCars,
            ["daily_capacity"] = s.DailyCapacity,
            ["landmarks"] = s.Landmarks,
            ["max_landmarks"] = s.MaxLandmarks,
            ["rent_levels"] = RentLevelsToArray(s.RentLevels),
            ["open_jobs"] = s.OpenJobs,
            ["unemployed"] = s.Unemployed,
            ["free_rooms"] = s.FreeRooms,
            ["state_hash"] = s.StateHash,
        };
    }

    private static GArray RentLevelsToArray(IReadOnlyList<RentLevelView> levels)
    {
        var array = new GArray();
        foreach (var level in levels) array.Add(new GDict { ["rent"] = level.Rent, ["satisfaction"] = level.Satisfaction });
        return array;
    }

    private static GDict CostsToDict(CostView costs)
    {
        var floors = new GDict();
        foreach (var kv in costs.Floors) floors[kv.Key] = kv.Value;
        var shops = new GDict();
        foreach (var kv in costs.Shops) shops[kv.Key] = kv.Value;
        return new GDict
        {
            ["floors"] = floors,
            ["shops"] = shops,
            ["elevator_upgrade"] = costs.ElevatorUpgrade,
            ["elevator_capacity"] = costs.ElevatorCapacity,
            ["elevator_car"] = costs.ElevatorCar,
            ["landmark"] = costs.Landmark,
            ["restock"] = costs.Restock,
        };
    }
}
