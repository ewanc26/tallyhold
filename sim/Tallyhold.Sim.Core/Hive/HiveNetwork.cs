using Tallyhold.Sim.Core.Quantise;

namespace Tallyhold.Sim.Core.Hive;

/// <summary>
/// The hive network (brief 6.9): one hidden layer and three output heads. The leave head decides departures; the
/// shop and job heads score the options a resident may choose. It is fixed-shape and integer-only.
/// Hidden units are clamped to 0 to 100. Each score is clamped to 0 to 100, then quantised with Scale when read.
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
    private readonly int[] _leave;   // [hidden unit], then the output bias
    private readonly int[] _shop;
    private readonly int[] _job;

    /// <summary>
    /// Builds a network from saved or computed weights. The leave weights are required. The shop and job heads
    /// default to zero so a version 2 or 3 save, and the neutral start, still have a valid network.
    /// </summary>
    public HiveNetwork(HiveSpec spec, int[] hiddenWeights, int[] outputWeights,
        int[]? shopWeights = null, int[]? jobWeights = null)
    {
        if (hiddenWeights.Length != spec.HiddenSize * InputCount)
            throw new ArgumentException("hidden weight count does not match the hive spec", nameof(hiddenWeights));

        Spec = spec;
        _hidden = (int[])hiddenWeights.Clone();
        _leave = Head(outputWeights, spec, "leave weight count does not match the hive spec");
        _shop = Head(shopWeights, spec, "shop weight count does not match the hive spec");
        _job = Head(jobWeights, spec, "job weight count does not match the hive spec");
    }

    public HiveSpec Spec { get; }
    public int HiddenSize => Spec.HiddenSize;
    public IReadOnlyList<int> HiddenWeights => _hidden;

    /// <summary>The leave head. The name is kept for version 3 saves and older callers.</summary>
    public IReadOnlyList<int> OutputWeights => _leave;
    public IReadOnlyList<int> ShopWeights => _shop;
    public IReadOnlyList<int> JobWeights => _job;

    /// <summary>
    /// The neutral start. Hidden-to-output weights are zero, so the leave score is the output bias alone. At the
    /// default bias of 100 it saturates at 100, which reproduces the rule-only outcome. The shop and job heads start
    /// at zero, so every option ties until learning separates them. Shop ties prefer a fuller shop, then tower order;
    /// job ties keep resident order.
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

        var leave = new int[spec.HiddenSize + 1];
        leave[spec.HiddenSize] = spec.InitialBiasWeight;
        return new HiveNetwork(spec, hidden, leave,
            new int[spec.HiddenSize + 1],
            new int[spec.HiddenSize + 1]);
    }

    /// <summary>The leave decision. Pure: it does not change the weights.</summary>
    public HiveDecision Decide(int[] inputs) => Decide(inputs, _leave, HiveChoice.Leave);

    /// <summary>The shop score for one candidate shop, given inputs built for that shop.</summary>
    public HiveDecision DecideShop(int[] inputs) => Decide(inputs, _shop, HiveChoice.Shop);

    /// <summary>The job score for one unemployed resident.</summary>
    public HiveDecision DecideJob(int[] inputs) => Decide(inputs, _job, HiveChoice.Job);

    private HiveDecision Decide(int[] inputs, int[] output, HiveChoice choice)
    {
        if (inputs.Length != InputCount) throw new ArgumentException("wrong input count", nameof(inputs));

        var hidden = new int[HiddenSize];
        for (int h = 0; h < HiddenSize; h++)
        {
            long sum = 0;
            for (int i = 0; i < InputCount; i++) sum += (long)inputs[i] * _hidden[h * InputCount + i];
            hidden[h] = Math.Clamp((int)(sum / WeightOne), Scale.Min, Scale.Max);
        }

        long outSum = (long)output[HiddenSize] * BiasInput;
        for (int h = 0; h < HiddenSize; h++) outSum += (long)hidden[h] * output[h];
        int raw = Math.Clamp((int)(outSum / WeightOne), Scale.Min, Scale.Max);

        int score = Scale.Quantise(raw);
        bool leave = choice == HiveChoice.Leave && score >= Spec.LeaveScoreThreshold;
        return new HiveDecision(inputs, hidden, score, leave, choice);
    }

    /// <summary>Read-only weights for one output head. The bias is the last element.</summary>
    public IReadOnlyList<int> WeightsFor(HiveChoice choice) => choice switch
    {
        HiveChoice.Shop => _shop,
        HiveChoice.Job => _job,
        _ => _leave,
    };

    /// <summary>Moves one input-to-hidden weight by delta, within the weight limit.</summary>
    public void AdjustHidden(int hiddenUnit, int input, int delta) =>
        Adjust(_hidden, hiddenUnit * InputCount + input, delta);

    /// <summary>Moves one leave hidden-to-output weight by delta. Index HiddenSize is the output bias.</summary>
    public void AdjustOutput(int index, int delta) => Adjust(_leave, index, delta);

    /// <summary>Moves one weight in the chosen output head by delta. Index HiddenSize is the output bias.</summary>
    public void AdjustOutput(HiveChoice choice, int index, int delta) =>
        Adjust(HeadArray(choice), index, delta);

    private int[] HeadArray(HiveChoice choice) => choice switch
    {
        HiveChoice.Shop => _shop,
        HiveChoice.Job => _job,
        _ => _leave,
    };

    private int[] Head(int[]? weights, HiveSpec spec, string message)
    {
        if (weights is null) return new int[spec.HiddenSize + 1];
        if (weights.Length != spec.HiddenSize + 1) throw new ArgumentException(message, nameof(weights));
        return (int[])weights.Clone();
    }

    private void Adjust(int[] weights, int index, int delta) =>
        weights[index] = Math.Clamp(weights[index] + delta, -Spec.WeightLimit, Spec.WeightLimit);
}
