using Tallyhold.Sim.Core.Quantise;

namespace Tallyhold.Sim.Core.Hive;

/// <summary>
/// Learning for the hive (brief 6.9), run once a day after satisfaction is updated. The reward says whether the day
/// went well. Each decision is nudged toward that outcome: a positive reward reinforces the choice that was made,
/// and a negative one reverses it. A leave decision reinforces leaving, or staying when the hive chose to stay.
/// Every step is an integer, and nothing uses floating point.
/// </summary>
public static class HiveLearning
{
    /// <summary>
    /// The day's reward: the change in mean satisfaction, plus income divided by the data divisor, clamped to the
    /// data range. The means are on the raw accumulator scale.
    /// </summary>
    public static int Reward(int startMean, int endMean, long income, HiveSpec spec)
    {
        long raw = (endMean - startMean) + income / spec.RewardIncomeDivisor;
        return (int)Math.Clamp(raw, -spec.RewardClamp, spec.RewardClamp);
    }

    /// <summary>
    /// Applies one day's learning. Decisions are visited in the order they were made. Within each, the hidden layer
    /// is updated first, then the output layer, so the output weights used are the ones that produced the decision.
    /// Shop and job choices reinforce the chosen option; leave uses its binary outcome.
    /// </summary>
    public static void Apply(HiveNetwork net, IReadOnlyList<HiveDecision> decisions, int reward)
    {
        var spec = net.Spec;
        reward = Math.Clamp(reward, -spec.RewardClamp, spec.RewardClamp);
        if (reward == 0 || spec.LearningRate == 0) return;

        // The step is the learning rate at the clamp, and it rounds up, so any non-zero reward moves weights.
        int step = (spec.LearningRate * Math.Abs(reward) + spec.RewardClamp - 1) / spec.RewardClamp;
        int direction = Math.Sign(reward);

        foreach (var d in decisions)
        {
            // A leave decision is pushed up on a positive reward and down on a negative one. A stay is the reverse.
            // A shop or job choice is always the chosen option, so a positive reward reinforces it.
            int push = d.Choice == HiveChoice.Leave
                ? direction * (d.Leave ? 1 : -1)
                : direction;
            var output = net.WeightsFor(d.Choice);

            for (int h = 0; h < net.HiddenSize; h++)
            {
                // A unit clamped at either end passes no gradient, and neither does a unit with no output weight.
                if (d.Hidden[h] <= Scale.Min || d.Hidden[h] >= Scale.Max) continue;
                int outSign = Math.Sign(output[h]);
                if (outSign == 0) continue;

                for (int i = 0; i < HiveNetwork.InputCount; i++)
                {
                    int inSign = Math.Sign(d.Inputs[i]);
                    if (inSign == 0) continue;
                    net.AdjustHidden(h, i, push * outSign * inSign * step);
                }
            }

            for (int h = 0; h < net.HiddenSize; h++)
            {
                if (d.Hidden[h] > Scale.Min) net.AdjustOutput(d.Choice, h, push * step);
            }
            net.AdjustOutput(d.Choice, net.HiddenSize, push * step);
        }
    }
}
