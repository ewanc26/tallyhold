using System.Text.Json;
using Tallyhold.Sim.Core.Data;

namespace Tallyhold.Sim.Core.Hive;

/// <summary>
/// The hive's shape and learning numbers, read from data/hive/network.json (brief 6.9). Every value must be a JSON
/// integer. Weights are fixed-point integers, where HiveNetwork.WeightOne (100) is 1.00.
/// </summary>
public sealed record HiveSpec
{
    public const int SupportedSchemaVersion = 1;

    /// <summary>Number of hidden units. The input and output counts are fixed by the code (see HiveFeatures).</summary>
    public required int HiddenSize { get; init; }

    /// <summary>Largest weight step per learning event, reached at |reward| = RewardClamp. Zero turns learning off.</summary>
    public required int LearningRate { get; init; }

    /// <summary>The reward is clamped to plus or minus this value before it is used.</summary>
    public required int RewardClamp { get; init; }

    /// <summary>Income is divided by this value before it joins the reward, so coins and satisfaction are comparable.</summary>
    public required int RewardIncomeDivisor { get; init; }

    /// <summary>Every weight is kept within plus or minus this value.</summary>
    public required int WeightLimit { get; init; }

    /// <summary>Starting size of the input-to-hidden weights. Their signs alternate, so the hidden units differ.</summary>
    public required int InitialHiddenWeight { get; init; }

    /// <summary>Starting output bias. At 100 the leave score is 100, so every eligible resident leaves as before the hive.</summary>
    public required int InitialBiasWeight { get; init; }

    /// <summary>A resident the hive scores at or above this value leaves, if the rule already made them eligible.</summary>
    public required int LeaveScoreThreshold { get; init; }

    public static HiveSpec FromJson(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var r = doc.RootElement;

        int schema = JsonFields.Int(r, "schemaVersion");
        if (schema != SupportedSchemaVersion)
            throw new InvalidDataException($"hive schemaVersion {schema} is not supported");

        var spec = new HiveSpec
        {
            HiddenSize = JsonFields.Int(r, "hiddenSize"),
            LearningRate = JsonFields.Int(r, "learningRate"),
            RewardClamp = JsonFields.Int(r, "rewardClamp"),
            RewardIncomeDivisor = JsonFields.Int(r, "rewardIncomeDivisor"),
            WeightLimit = JsonFields.Int(r, "weightLimit"),
            InitialHiddenWeight = JsonFields.Int(r, "initialHiddenWeight"),
            InitialBiasWeight = JsonFields.Int(r, "initialBiasWeight"),
            LeaveScoreThreshold = JsonFields.Int(r, "leaveScoreThreshold"),
        };
        spec.Validate();
        return spec;
    }

    private void Validate()
    {
        Range(HiddenSize, nameof(HiddenSize), 1, 32);
        Range(LearningRate, nameof(LearningRate), 0, 100);
        Range(RewardClamp, nameof(RewardClamp), 1, 100);
        Range(RewardIncomeDivisor, nameof(RewardIncomeDivisor), 1, 100_000);
        Range(WeightLimit, nameof(WeightLimit), 100, 100_000);
        Range(InitialHiddenWeight, nameof(InitialHiddenWeight), 0, WeightLimit);
        Range(InitialBiasWeight, nameof(InitialBiasWeight), 0, WeightLimit);
        Range(LeaveScoreThreshold, nameof(LeaveScoreThreshold), 0, 100);
    }

    private static void Range(int value, string name, int min, int max)
    {
        if (value < min || value > max)
            throw new InvalidDataException($"hive field '{name}' must be from {min} to {max}, not {value}");
    }
}
