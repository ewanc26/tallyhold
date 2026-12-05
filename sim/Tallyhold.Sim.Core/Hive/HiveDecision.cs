namespace Tallyhold.Sim.Core.Hive;

/// <summary>
/// One hive decision, kept so learning can use the inputs and hidden activations that produced it.
/// Score is the quantised leave score, from 0 to 100. Leave is true when the score reaches the threshold.
/// </summary>
public sealed record HiveDecision(int[] Inputs, int[] Hidden, int Score, bool Leave);
