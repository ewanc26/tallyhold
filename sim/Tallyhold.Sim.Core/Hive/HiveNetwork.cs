using Tallyhold.Sim.Core.Quantise;

namespace Tallyhold.Sim.Core.Hive;

/// <summary>
/// The hive network (brief 6.9): one hidden layer and one leave score. It is fixed-shape and integer-only.
/// Hidden units are clamped to 0 to 100. The score is clamped to 0 to 100, then quantised with Scale when read.
/// Weights are fixed-point, so WeightOne is 1.00. Integer division truncates toward zero, which is deterministic.
/// </summary>
public sealed class HiveNetwork
{
    /// <summary>Fixed-point scale of every weight.</summary>
    public const int WeightOne = 100;

    /// <summary>The constant input that feeds the hidden units.</summary>
    public const int BiasInput = Scale.Max;

    /// <summary>Inputs per hidden unit: the data inputs plus the bias.</summary>
    public const int InputCount = HiveFeatures.Count + 1;

    private readonly int[] _hidden;  // [hidden unit * InputCount + input]
    private readonly int[] _output;  // [hidden unit], then the output bias

    /// <summary>Builds a network from saved or computed weights. Lengths must match the spec.</summary>
    public HiveNetwork(HiveSpec spec, int[] hiddenWeights, int[] outputWeights)
    {
        if (hiddenWeights.Length != spec.HiddenSize * InputCount)
            throw new ArgumentException("hidden weight count does not match the hive spec", nameof(hiddenWeights));
        if (outputWeights.Length != spec.HiddenSize + 1)
            throw new ArgumentException("output weight count does not match the hive spec", nameof(outputWeights));

        Spec = spec;
        _hidden = (int[])hiddenWeights.Clone();
        _output = (int[])outputWeights.Clone();
    }

    public HiveSpec Spec { get; }
    public int HiddenSize => Spec.HiddenSize;
    public IReadOnlyList<int> HiddenWeights => _hidden;
    public IReadOnlyList<int> OutputWeights => _output;

    /// <summary>
    /// The neutral start. Hidden-to-output weights are zero, so the score is the output bias alone. At the default
    /// bias of 100 it saturates at 100, which reproduces the rule-only outcome.
    /// </summary>
    public static HiveNetwork Initial(HiveSpec spec)
    {
        var hidden = new int[spec.HiddenSize * InputCount];
        for (int h = 0; h < spec.HiddenSize; h++)
        {
            for (int i = 0; i < InputCount; i++)
            {
                int sign = (h + i) % 2 == 0 ? 1 : -1;
                hidden[h * InputCount + i] = sign * spec.InitialHiddenWeight;
            }
        }

        var output = new int[spec.HiddenSize + 1];
        output[spec.HiddenSize] = spec.InitialBiasWeight;
        return new HiveNetwork(spec, hidden, output);
    }

    /// <summary>Forward pass. Pure: it does not change the weights.</summary>
    public HiveDecision Decide(int[] inputs)
    {
        if (inputs.Length != InputCount) throw new ArgumentException("wrong input count", nameof(inputs));

        var hidden = new int[HiddenSize];
        for (int h = 0; h < HiddenSize; h++)
        {
            long sum = 0;
            for (int i = 0; i < InputCount; i++) sum += (long)inputs[i] * _hidden[h * InputCount + i];
            hidden[h] = Math.Clamp((int)(sum / WeightOne), Scale.Min, Scale.Max);
        }

        long outSum = (long)_output[HiddenSize] * BiasInput;
        for (int h = 0; h < HiddenSize; h++) outSum += (long)hidden[h] * _output[h];
        int raw = Math.Clamp((int)(outSum / WeightOne), Scale.Min, Scale.Max);

        int score = Scale.Quantise(raw);
        return new HiveDecision(inputs, hidden, score, score >= Spec.LeaveScoreThreshold);
    }

    /// <summary>Moves one input-to-hidden weight by delta, within the weight limit.</summary>
    public void AdjustHidden(int hiddenUnit, int input, int delta) =>
        Adjust(_hidden, hiddenUnit * InputCount + input, delta);

    /// <summary>Moves one hidden-to-output weight by delta. Index HiddenSize is the output bias.</summary>
    public void AdjustOutput(int index, int delta) => Adjust(_output, index, delta);

    private void Adjust(int[] weights, int index, int delta) =>
        weights[index] = Math.Clamp(weights[index] + delta, -Spec.WeightLimit, Spec.WeightLimit);
}
