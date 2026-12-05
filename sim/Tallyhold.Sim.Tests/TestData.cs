using Tallyhold.Sim.Core.Data;
using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Rules;

namespace Tallyhold.Sim.Tests;

/// <summary>Loads the real data directory, so tests exercise the shipped balance and rules.</summary>
internal static class TestData
{
    public static string DataDir
    {
        get
        {
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir is not null && !Directory.Exists(Path.Combine(dir.FullName, "data")))
                dir = dir.Parent;
            return dir is null
                ? throw new DirectoryNotFoundException("could not find the data directory")
                : Path.Combine(dir.FullName, "data");
        }
    }

    public static (Balance Balance, RuleEngine Rules) Load() => ContentLoader.Load(DataDir);
}
