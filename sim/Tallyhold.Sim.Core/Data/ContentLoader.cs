using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Rules;

namespace Tallyhold.Sim.Core.Data;

/// <summary>Loads balance and rules from a data directory. The only file IO in the core.</summary>
public static class ContentLoader
{
    public static (Balance Balance, RuleEngine Rules) Load(string dataDir)
    {
        string balancePath = Path.Combine(dataDir, "balance", "spike.json");
        var balance = Balance.FromJson(File.ReadAllText(balancePath));

        string rulesDir = Path.Combine(dataDir, "rules");
        var ruleJson = Directory.GetFiles(rulesDir, "*.json")
            .OrderBy(p => p, StringComparer.Ordinal)
            .Select(File.ReadAllText)
            .ToList();

        return (balance, RuleEngine.Load(ruleJson));
    }
}
