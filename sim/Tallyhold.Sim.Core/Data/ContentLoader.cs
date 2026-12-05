using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Rules;

namespace Tallyhold.Sim.Core.Data;

/// <summary>Loads balance, shop types and rules from a data directory. The only file IO in the core.</summary>
public static class ContentLoader
{
    public static (Balance Balance, RuleEngine Rules) Load(string dataDir)
    {
        string balancePath = Path.Combine(dataDir, "balance", "spike.json");
        var balance = Balance.FromJson(File.ReadAllText(balancePath));
        balance = balance with
        {
            Shops = LoadShops(dataDir, balance),
            Hive = HiveSpec.FromJson(File.ReadAllText(Path.Combine(dataDir, "hive", "network.json"))),
        };

        string rulesDir = Path.Combine(dataDir, "rules");
        var ruleJson = Directory.GetFiles(rulesDir, "*.json")
            .OrderBy(p => p, StringComparer.Ordinal)
            .Select(File.ReadAllText)
            .ToList();

        return (balance, RuleEngine.Load(ruleJson));
    }

    /// <summary>
    /// One file per shop type. The id must match the file name, and must not reuse a floor kind,
    /// so a player-facing kind always means one thing.
    /// </summary>
    private static IReadOnlyDictionary<string, ShopSpec> LoadShops(string dataDir, Balance balance)
    {
        var shops = new Dictionary<string, ShopSpec>(StringComparer.Ordinal);
        var files = Directory.GetFiles(Path.Combine(dataDir, "shops"), "*.json")
            .OrderBy(p => p, StringComparer.Ordinal);

        foreach (var path in files)
        {
            var spec = ShopSpec.FromJson(File.ReadAllText(path));
            string expected = Path.GetFileNameWithoutExtension(path);
            if (spec.Id != expected)
                throw new InvalidDataException($"shop file '{Path.GetFileName(path)}' must have id '{expected}', not '{spec.Id}'");
            if (balance.Floors.ContainsKey(spec.Id))
                throw new InvalidDataException($"shop id '{spec.Id}' clashes with a floor kind");
            shops.Add(spec.Id, spec);
        }
        return shops;
    }
}
