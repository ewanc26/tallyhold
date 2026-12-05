using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Rules;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Files: the atomic write, the backup, and the fallback when the main save is damaged.</summary>
public class SaveStoreTests : IDisposable
{
    private readonly string _dir = Path.Combine(Path.GetTempPath(), "tallyhold-save-" + Guid.NewGuid().ToString("N"));
    private readonly Balance _balance;
    private readonly RuleEngine _rules;

    public SaveStoreTests()
    {
        Directory.CreateDirectory(_dir);
        (_balance, _rules) = TestData.Load();
    }

    public void Dispose()
    {
        if (Directory.Exists(_dir)) Directory.Delete(_dir, recursive: true);
    }

    private string FilePath(string name = "save.json") => Path.Combine(_dir, name);

    private CoreSim Game(int days)
    {
        var sim = new CoreSim(7, _balance with { StartingCoins = 500 }, _rules);
        sim.PlaceFloor("home");
        for (int i = 0; i < days; i++) sim.EndDay();
        return sim;
    }

    [Fact]
    public void A_first_write_creates_the_save_and_leaves_no_temporary_file()
    {
        var result = SaveStore.Write(FilePath(), Game(1));

        Assert.True(result.Accepted);
        Assert.True(File.Exists(FilePath()));
        Assert.False(File.Exists(FilePath() + SaveStore.TempSuffix));
        Assert.False(File.Exists(FilePath() + SaveStore.BackupSuffix));
    }

    [Fact]
    public void A_second_write_keeps_the_previous_save_as_the_backup()
    {
        SaveStore.Write(FilePath(), Game(1));
        string first = File.ReadAllText(FilePath());

        SaveStore.Write(FilePath(), Game(2));

        Assert.Equal(first, File.ReadAllText(FilePath() + SaveStore.BackupSuffix));
        Assert.NotEqual(first, File.ReadAllText(FilePath()));
    }

    [Fact]
    public void A_load_reads_the_main_save()
    {
        SaveStore.Write(FilePath(), Game(2));

        var result = SaveStore.Load(FilePath(), _balance, _rules);

        Assert.True(result.Accepted);
        Assert.Equal("main", result.Source);
        Assert.Equal(2, result.Game!.State.Day);
    }

    [Fact]
    public void A_damaged_main_save_falls_back_to_the_backup_and_says_so()
    {
        SaveStore.Write(FilePath(), Game(1));
        SaveStore.Write(FilePath(), Game(3));
        File.WriteAllText(FilePath(), "{ truncated");

        var result = SaveStore.Load(FilePath(), _balance, _rules);

        Assert.True(result.Accepted);
        Assert.Equal("backup", result.Source);
        Assert.Equal(1, result.Game!.State.Day);
        Assert.Contains(SaveFormat.Reasons.Unreadable, result.Detail);
    }

    [Fact]
    public void Writing_over_a_damaged_save_keeps_the_good_backup()
    {
        SaveStore.Write(FilePath(), Game(1));
        SaveStore.Write(FilePath(), Game(2));
        string backup = File.ReadAllText(FilePath() + SaveStore.BackupSuffix);
        File.WriteAllText(FilePath(), "{ truncated");

        var result = SaveStore.Write(FilePath(), Game(3));

        Assert.True(result.Accepted);
        Assert.Equal(backup, File.ReadAllText(FilePath() + SaveStore.BackupSuffix));
        Assert.Equal("{ truncated", File.ReadAllText(FilePath() + SaveStore.CorruptSuffix));
    }

    [Fact]
    public void A_missing_save_is_reported_as_missing()
    {
        var result = SaveStore.Load(FilePath(), _balance, _rules);

        Assert.False(result.Accepted);
        Assert.Equal(SaveFormat.Reasons.Missing, result.Reason);
    }

    [Fact]
    public void A_damaged_save_with_no_backup_is_rejected_and_not_loaded()
    {
        File.WriteAllText(FilePath(), "{ truncated");

        var result = SaveStore.Load(FilePath(), _balance, _rules);

        Assert.False(result.Accepted);
        Assert.Null(result.Game);
        Assert.Equal("main", result.Source);
    }
}
