using System.Text.Json;
using Tallyhold.Sim.Core.Data;
using Tallyhold.Sim.Core.Debugging;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Simulation;

// Headless diagnostics and debug tools, printed as JSON.
//   tallyhold-cli --data <dir> [--seed N] [--days N] [--place kind]... [--upgrades N] [--save <path>]
//   tallyhold-cli --data <dir> --edit <save> --patch <edit.json> [--unsafe] [--out <save>]
//   tallyhold-cli --data <dir> --replay <replay.json> [--compare <save>]
// The scenario schema version is 2: it includes each day's events and state-hash list.
const int ScenarioSchemaVersion = 2;
const int ToolSchemaVersion = 1;

string dataDir = "data";
ulong seed = 1;
int days = 10;
int upgrades = 0;
var places = new List<string>();
string editPath = "";
string patchPath = "";
string outPath = "";
string replayPath = "";
string comparePath = "";
string savePath = "";
bool unsafeEdit = false;

for (int i = 0; i < args.Length; i++)
{
    switch (args[i])
    {
        case "--data": dataDir = args[++i]; break;
        case "--seed": seed = ulong.Parse(args[++i]); break;
        case "--days": days = int.Parse(args[++i]); break;
        case "--upgrades": upgrades = int.Parse(args[++i]); break;
        case "--place": places.Add(args[++i]); break;
        case "--edit": editPath = args[++i]; break;
        case "--patch": patchPath = args[++i]; break;
        case "--out": outPath = args[++i]; break;
        case "--unsafe": unsafeEdit = true; break;
        case "--replay": replayPath = args[++i]; break;
        case "--compare": comparePath = args[++i]; break;
        case "--save": savePath = args[++i]; break;
        default:
            Console.Error.WriteLine($"unknown argument {args[i]}");
            return 2;
    }
}

if (editPath.Length > 0 && replayPath.Length > 0)
{
    Console.Error.WriteLine("choose one of --edit or --replay");
    return 2;
}

var (balance, rules) = ContentLoader.Load(dataDir);
if (editPath.Length > 0) return RunEdit(editPath, patchPath, outPath, unsafeEdit, balance, rules);
if (replayPath.Length > 0) return RunReplay(replayPath, comparePath, balance, rules);

var sim = new Simulation(seed, balance, rules);
var commandResults = new List<object>();
foreach (var kind in places) commandResults.Add(new { command = "place_floor", kind, result = sim.PlaceFloor(kind) });
for (int u = 0; u < upgrades; u++) commandResults.Add(new { command = "upgrade_elevator", result = sim.UpgradeElevator() });

var reports = new List<object>();
var dayHashes = new List<object>();
for (int d = 0; d < days; d++)
{
    var report = sim.EndDay();
    reports.Add(report);
    dayHashes.Add(new { day = report.Day, hash = sim.Snapshot().StateHash });
}

if (savePath.Length > 0)
{
    var written = SaveStore.Write(savePath, sim);
    if (!written.Accepted)
    {
        Console.Error.WriteLine($"cannot write {savePath}: {written.Reason}");
        return 1;
    }
}

Print(new
{
    schemaVersion = ScenarioSchemaVersion,
    mode = "scenario",
    seed,
    commands = commandResults,
    days = reports,
    dayHashes,
    saved = savePath.Length > 0 ? savePath : null,
    final = sim.Snapshot(),
});
return 0;

int RunEdit(string save, string patch, string output, bool unsafeEdit, Tallyhold.Sim.Core.Economy.Balance balance,
    Tallyhold.Sim.Core.Rules.RuleEngine rules)
{
    if (patch.Length == 0)
    {
        Console.Error.WriteLine("--edit needs --patch <edit.json>");
        return 2;
    }
    string saveText, patchText;
    try
    {
        saveText = File.ReadAllText(save);
        patchText = File.ReadAllText(patch);
    }
    catch (Exception e) when (e is IOException or UnauthorizedAccessException)
    {
        Console.Error.WriteLine(e.Message);
        return 1;
    }

    var edit = SaveEditor.Apply(saveText, patchText, balance, rules, validate: !unsafeEdit);
    if (!edit.Accepted)
    {
        Print(new { schemaVersion = ToolSchemaVersion, mode = "edit", accepted = false, reason = edit.Reason, detail = edit.Detail });
        return 1;
    }

    string target = output.Length > 0 ? output : save;
    var write = SaveStore.WriteText(target, edit.Json!);
    bool logged = true;
    if (edit.Unsafe)
        logged = SaveEditor.LogUnsafe(target + ".unsafe.log", $"patch {patch} via {save}");

    int day = -1;
    string stateHash = "";
    var reread = SaveReader.Read(edit.Json!, balance, rules);
    if (reread.Accepted)
    {
        day = reread.Game!.State.Day;
        stateHash = reread.Game.Snapshot().StateHash;
    }

    Print(new
    {
        schemaVersion = ToolSchemaVersion,
        mode = "edit",
        accepted = write.Accepted,
        reason = write.Reason,
        detail = edit.Detail,
        edit.Unsafe,
        outFile = target,
        day,
        stateHash,
        unsafeLogged = !edit.Unsafe || logged,
    });
    return write.Accepted && (!edit.Unsafe || logged) ? 0 : 1;
}

int RunReplay(string replay, string compare, Tallyhold.Sim.Core.Economy.Balance balance,
    Tallyhold.Sim.Core.Rules.RuleEngine rules)
{
    string replayText;
    string? saveText = null;
    try
    {
        replayText = File.ReadAllText(replay);
        if (compare.Length > 0) saveText = File.ReadAllText(compare);
    }
    catch (Exception e) when (e is IOException or UnauthorizedAccessException)
    {
        Console.Error.WriteLine(e.Message);
        return 1;
    }

    var result = Replay.Run(replayText, saveText, balance, rules);
    Print(new
    {
        schemaVersion = ToolSchemaVersion,
        mode = "replay",
        accepted = result.Accepted,
        reason = result.Reason,
        detail = result.Detail,
        day = result.Day,
        stateHash = result.StateHash,
        dayHashes = result.DayHashes,
        commands = result.Commands,
        compared = result.Compared,
        match = result.Match,
        firstDivergenceDay = result.FirstDivergenceDay,
    });
    return result.Accepted && (!result.Compared || result.Match) ? 0 : 1;
}

void Print(object value) => Console.WriteLine(JsonSerializer.Serialize(value,
    new JsonSerializerOptions { WriteIndented = true, PropertyNamingPolicy = JsonNamingPolicy.CamelCase }));
