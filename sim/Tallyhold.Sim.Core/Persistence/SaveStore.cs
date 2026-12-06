using System.Text;
using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Rules;
using Tallyhold.Sim.Core.Simulation;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Core.Persistence;

/// <summary>
/// Files for saves. A write goes to a temporary file, is flushed to disk, and then replaces the save. The
/// previous save becomes the backup. A save that is already unreadable is moved aside to .corrupt, so the
/// backup is never replaced by a broken file. A load that falls back to the backup says so in Source.
/// </summary>
public static class SaveStore
{
    public const string BackupSuffix = ".bak";
    public const string TempSuffix = ".tmp";
    public const string CorruptSuffix = ".corrupt";

    public static CommandResult Write(string path, CoreSim sim) => WriteText(path, SaveFormat.Write(sim));

    /// <summary>Writes save JSON with the same atomic replace and backup rules as a normal save.</summary>
    public static CommandResult WriteText(string path, string json)
    {
        string temp = path + TempSuffix;
        try
        {
            var full = Path.GetFullPath(path);
            Directory.CreateDirectory(Path.GetDirectoryName(full)!);
            using (var stream = new FileStream(temp, FileMode.Create, FileAccess.Write, FileShare.None))
            {
                byte[] bytes = Encoding.UTF8.GetBytes(json);
                stream.Write(bytes, 0, bytes.Length);
                stream.Flush(flushToDisk: true);
            }

            if (!File.Exists(path))
                File.Move(temp, path);
            else if (IsWellFormedFile(path))
                File.Replace(temp, path, path + BackupSuffix, ignoreMetadataErrors: true);
            else
            {
                File.Move(path, path + CorruptSuffix, overwrite: true);
                File.Move(temp, path);
            }
            return CommandResult.Ok();
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return CommandResult.Reject(SaveFormat.Reasons.IoError);
        }
    }

    /// <summary>Loads the save at path. If it is missing or rejected, the backup is tried, and Source says which was used.</summary>
    public static LoadResult Load(string path, Balance balance, RuleEngine rules)
    {
        string backup = path + BackupSuffix;
        if (!File.Exists(path) && !File.Exists(backup))
            return new LoadResult(false, SaveFormat.Reasons.Missing, $"no save at {path}", string.Empty, null);

        var main = File.Exists(path)
            ? ReadFile(path, balance, rules)
            : new LoadResult(false, SaveFormat.Reasons.Missing, $"no save at {path}", string.Empty, null);
        if (main.Accepted)
            return main with { Source = "main" };
        if (!File.Exists(backup))
            return main with { Source = "main" };

        var fallback = ReadFile(backup, balance, rules);
        if (!fallback.Accepted)
            return main with { Source = "main" };
        return fallback with
        {
            Source = "backup",
            Detail = $"main save rejected ({main.Reason}): {main.Detail}",
        };
    }

    private static LoadResult ReadFile(string file, Balance balance, RuleEngine rules)
    {
        try
        {
            return SaveReader.Read(File.ReadAllText(file), balance, rules);
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return new LoadResult(false, SaveFormat.Reasons.IoError, e.Message, string.Empty, null);
        }
    }

    private static bool IsWellFormedFile(string file)
    {
        try
        {
            return SaveFormat.IsWellFormed(File.ReadAllText(file));
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            return false;
        }
    }
}
