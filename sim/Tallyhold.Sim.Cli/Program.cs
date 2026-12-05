using System.Text.Json;
using Tallyhold.Sim.Core.Data;
using Tallyhold.Sim.Core.Simulation;

// Headless diagnostics: runs a seeded tower for N days and prints the state as JSON.
// Usage: tallyhold-cli --data <dir> [--seed N] [--days N] [--place kind]... [--upgrades N]
const int SchemaVersion = 1;

string dataDir = "data";
ulong seed = 1;
int days = 10;
int upgrades = 0;
var places = new List<string>();

for (int i = 0; i < args.Length; i++)
{
    switch (args[i])
    {
        case "--data": dataDir = args[++i]; break;
        case "--seed": seed = ulong.Parse(args[++i]); break;
        case "--days": days = int.Parse(args[++i]); break;
        case "--upgrades": upgrades = int.Parse(args[++i]); break;
        case "--place": places.Add(args[++i]); break;
        default:
            Console.Error.WriteLine($"unknown argument {args[i]}");
            return 2;
    }
}

var (balance, rules) = ContentLoader.Load(dataDir);
var sim = new Simulation(seed, balance, rules);

var commandResults = new List<object>();
foreach (var kind in places) commandResults.Add(new { command = "place_floor", kind, result = sim.PlaceFloor(kind) });
for (int u = 0; u < upgrades; u++) commandResults.Add(new { command = "upgrade_elevator", result = sim.UpgradeElevator() });

var reports = new List<object>();
for (int d = 0; d < days; d++)
{
    var report = sim.EndDay();
    reports.Add(report);
}

var output = new
{
    schemaVersion = SchemaVersion,
    seed,
    commands = commandResults,
    days = reports,
    final = sim.Snapshot(),
};

Console.WriteLine(JsonSerializer.Serialize(output, new JsonSerializerOptions { WriteIndented = true, PropertyNamingPolicy = JsonNamingPolicy.CamelCase }));
return 0;
