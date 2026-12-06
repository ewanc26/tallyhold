namespace Tallyhold.Sim.Core.Hive;

/// <summary>Which output head made a decision. Leave is a threshold decision; shop and job are choices.</summary>
public enum HiveChoice
{
    Leave,
    Shop,
    Job,
}

/// <summary>
/// One hive decision, kept so learning can use the inputs and hidden activations that produced it.
/// Score is the quantised output, from 0 to 100. Leave is true when the leave score reaches the threshold.
/// OptionFloorId is the chosen shop or office, and ResidentId is the resident the decision belongs to, when known.
/// </summary>
public sealed record HiveDecision(
    int[] Inputs,
    int[] Hidden,
    int Score,
    bool Leave,
    HiveChoice Choice = HiveChoice.Leave,
    int OptionFloorId = 0,
    int ResidentId = 0);
