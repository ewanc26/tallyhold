using Tallyhold.Sim.Core.Economy;
using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Persistence;
using Tallyhold.Sim.Core.Rules;
using Tallyhold.Sim.Core.Tower;
using Xunit;
using CoreSim = Tallyhold.Sim.Core.Simulation.Simulation;

namespace Tallyhold.Sim.Tests;

/// <summary>Daily hive learning: direction, clamping, zero learning rate, and determinism with learning on.</summary>
public class HiveLearningTests
{
    private static int[] Inputs() => [10, 40, 20, 100, 50, 30, 20, HiveNetwork.BiasInput];

    private static HiveNetwork Neutral(HiveSpec spec) => HiveNetwork.Initial(spec);

    [Fact]
    public void A_positive_reward_reinforces_a_leave_decision()
    {
        var spec = TestData.Load().Balance.Hive!;
        var net = Neutral(spec);
        var decision = net.Decide(Inputs());
        int before = net.OutputWeights[spec.HiddenSize];

        HiveLearning.Apply(net, [decision], spec.RewardClamp);

        Assert.True(decision.Leave);
        Assert.True(net.OutputWeights[spec.HiddenSize] > before);
    }

    [Fact]
    public void A_negative_reward_weakens_a_leave_decision()
    {
        var spec = TestData.Load().Balance.Hive!;
        var net = Neutral(spec);
        var decision = net.Decide(Inputs());
        int before = net.OutputWeights[spec.HiddenSize];

        HiveLearning.Apply(net, [decision], -spec.RewardClamp);

        Assert.True(net.OutputWeights[spec.HiddenSize] < before);
    }

    [Fact]
    public void A_positive_reward_on_a_stay_decision_lowers_the_bias()
    {
        var spec = TestData.Load().Balance.Hive!;
        var net = new HiveNetwork(spec,
            new int[spec.HiddenSize * HiveNetwork.InputCount],
            new int[spec.HiddenSize + 1]);
        var decision = net.Decide(Inputs());
        int before = net.OutputWeights[spec.HiddenSize];
        Assert.False(decision.Leave);

        HiveLearning.Apply(net, [decision], spec.RewardClamp);

        Assert.True(net.OutputWeights[spec.HiddenSize] < before);
    }

    [Fact]
    public void Rewards_beyond_the_clamp_are_treated_as_the_clamp()
    {
        var spec = TestData.Load().Balance.Hive!;
        var clamped = Neutral(spec);
        var unclamped = Neutral(spec);
        var decision = clamped.Decide(Inputs());

        HiveLearning.Apply(clamped, [decision], spec.RewardClamp);
        HiveLearning.Apply(unclamped, [decision], spec.RewardClamp * 1000);

        Assert.Equal(clamped.OutputWeights, unclamped.OutputWeights);
        Assert.Equal(clamped.HiddenWeights, unclamped.HiddenWeights);
    }

    [Fact]
    public void The_reward_is_clamped_to_the_data_range()
    {
        var spec = TestData.Load().Balance.Hive!;

        Assert.Equal(spec.RewardClamp, HiveLearning.Reward(0, 100, 0, spec));
        Assert.Equal(-spec.RewardClamp, HiveLearning.Reward(100, 0, 0, spec));
        Assert.Equal(0, HiveLearning.Reward(50, 50, 0, spec));
    }

    [Fact]
    public void A_zero_reward_leaves_the_weights_unchanged()
    {
        var spec = TestData.Load().Balance.Hive!;
        var net = Neutral(spec);
        var before = net.OutputWeights.ToArray();

        HiveLearning.Apply(net, [net.Decide(Inputs())], 0);

        Assert.Equal(before, net.OutputWeights);
    }

    [Fact]
    public void A_zero_learning_rate_leaves_the_weights_unchanged()
    {
        var spec = TestData.Load().Balance.Hive! with { LearningRate = 0 };
        var net = Neutral(spec);
        var hiddenBefore = net.HiddenWeights.ToArray();
        var outputBefore = net.OutputWeights.ToArray();

        HiveLearning.Apply(net, [net.Decide(Inputs())], spec.RewardClamp);

        Assert.Equal(hiddenBefore, net.HiddenWeights);
        Assert.Equal(outputBefore, net.OutputWeights);
    }

    [Fact]
    public void Repeated_bad_days_lower_the_leave_score_of_a_leave_decision()
    {
        var spec = TestData.Load().Balance.Hive!;
        var net = Neutral(spec);
        int before = net.Decide(Inputs()).Score;

        for (int day = 0; day < 5; day++)
        {
            HiveLearning.Apply(net, [net.Decide(Inputs())], -spec.RewardClamp);
        }

        Assert.True(net.Decide(Inputs()).Score < before);
    }

    [Fact]
    public void Weights_stay_within_the_weight_limit()
    {
        var spec = TestData.Load().Balance.Hive!;
        var net = Neutral(spec);

        for (int day = 0; day < 2000; day++)
        {
            HiveLearning.Apply(net, [net.Decide(Inputs())], spec.RewardClamp);
        }

        Assert.All(net.OutputWeights, w => Assert.InRange(w, -spec.WeightLimit, spec.WeightLimit));
        Assert.All(net.HiddenWeights, w => Assert.InRange(w, -spec.WeightLimit, spec.WeightLimit));
    }

    /// <summary>The balance the scenario runs on. A save taken from it must be read back with the same balance.</summary>
    private static Balance ScenarioBalance(Balance b) => b with
    {
        StartingCoins = 10_000,
        StartingSatisfaction = 15,
        StartingRentLevel = b.RentLevels.Count - 1,
    };

    private static CoreSim Scenario(Balance b, RuleEngine r, ulong seed)
    {
        // Residents start below the leave threshold and pay the dearest rent, so the hive makes departure decisions
        // and the day's falling satisfaction gives the learning a reward.
        var sim = new CoreSim(seed, ScenarioBalance(b), r);
        sim.PlaceFloor("home");
        sim.PlaceFloor("home");
        sim.PlaceFloor("office");
        sim.PlaceFloor("cafe");
        return sim;
    }

    [Fact]
    public void Identical_runs_give_identical_hashes_each_day_with_learning()
    {
        var (b, r) = TestData.Load();
        var a = Scenario(b, r, 20260512);
        var c = Scenario(b, r, 20260512);
        var initial = HiveNetwork.Initial(b.Hive!);

        for (int day = 0; day < 20; day++)
        {
            a.EndDay();
            c.EndDay();
            Assert.Equal(TowerHash.Of(a.State), TowerHash.Of(c.State));
        }

        // Learning must actually have happened, or the test proves nothing.
        Assert.NotEqual(initial.OutputWeights.ToArray(), a.State.Hive.OutputWeights.ToArray());
    }

    [Fact]
    public void A_save_taken_mid_learning_resumes_to_an_identical_hash()
    {
        var (b, r) = TestData.Load();
        var sim = Scenario(b, r, 20260512);
        for (int day = 0; day < 20; day++) sim.EndDay();
        var initial = HiveNetwork.Initial(b.Hive!);
        Assert.NotEqual(initial.OutputWeights.ToArray(), sim.State.Hive.OutputWeights.ToArray());

        var result = SaveReader.Read(SaveFormat.Write(sim), ScenarioBalance(b), r);
        Assert.True(result.Accepted, result.Reason + ": " + result.Detail);
        var loaded = result.Game!;

        for (int day = 0; day < 8; day++)
        {
            sim.EndDay();
            loaded.EndDay();
            Assert.Equal(TowerHash.Of(sim.State), TowerHash.Of(loaded.State));
        }
    }

    [Fact]
    public void With_learning_switched_off_the_scenario_still_departs_residents()
    {
        var (b, r) = TestData.Load();
        var off = b with { Hive = b.Hive! with { LearningRate = 0 } };
        var sim = Scenario(off, r, 20260512);
        var initial = HiveNetwork.Initial(off.Hive!);

        int departures = 0;
        for (int day = 0; day < 20; day++) departures += sim.EndDay().Departures;

        Assert.True(departures > 0, "the scenario must exercise departures to test learning");
        Assert.Equal(initial.OutputWeights.ToArray(), sim.State.Hive.OutputWeights.ToArray());
        Assert.Equal(initial.HiddenWeights.ToArray(), sim.State.Hive.HiddenWeights.ToArray());
    }
}
