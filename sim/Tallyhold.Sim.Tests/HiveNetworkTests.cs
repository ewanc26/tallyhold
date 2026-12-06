using Tallyhold.Sim.Core.Hive;
using Tallyhold.Sim.Core.Quantise;
using Xunit;

namespace Tallyhold.Sim.Tests;

/// <summary>The hive network on its own: shape from data, forward pass, and the neutral start.</summary>
public class HiveNetworkTests
{
    private static HiveSpec Spec() => TestData.Load().Balance.Hive!;

    private static int[] Inputs(int satisfaction) =>
        [satisfaction, 40, 20, 100, 50, 30, 60, HiveNetwork.BiasInput];

    [Fact]
    public void The_shipped_data_gives_the_hive_its_shape()
    {
        var spec = Spec();

        Assert.Equal(4, spec.HiddenSize);
        Assert.Equal(2, spec.LearningRate);
        var net = HiveNetwork.Initial(spec);
        Assert.Equal(spec.HiddenSize * HiveNetwork.InputCount, net.HiddenWeights.Count);
        Assert.Equal(spec.HiddenSize + 1, net.OutputWeights.Count);
        Assert.Equal(spec.HiddenSize + 1, net.ShopWeights.Count);
        Assert.Equal(spec.HiddenSize + 1, net.JobWeights.Count);
    }

    [Fact]
    public void The_forward_pass_is_deterministic()
    {
        var net = HiveNetwork.Initial(Spec());

        var first = net.Decide(Inputs(35));
        var second = net.Decide(Inputs(35));

        Assert.Equal(first.Hidden, second.Hidden);
        Assert.Equal(first.Score, second.Score);
        Assert.Equal(first.Leave, second.Leave);
        Assert.Equal(first.Choice, second.Choice);
        Assert.Equal(net.DecideShop(Inputs(35)).Score, net.DecideShop(Inputs(35)).Score);
        Assert.Equal(net.DecideJob(Inputs(35)).Score, net.DecideJob(Inputs(35)).Score);
    }

    [Fact]
    public void Hidden_and_output_values_stay_on_the_0_to_100_scale()
    {
        var net = HiveNetwork.Initial(Spec());
        for (int satisfaction = Scale.Min; satisfaction <= Scale.Max; satisfaction += 5)
        {
            var d = net.Decide(Inputs(satisfaction));

            Assert.All(d.Hidden, h => Assert.InRange(h, Scale.Min, Scale.Max));
            Assert.InRange(d.Score, Scale.Min, Scale.Max);
            Assert.Equal(Scale.Quantise(d.Score), d.Score);
            Assert.InRange(net.DecideShop(d.Inputs).Score, Scale.Min, Scale.Max);
            Assert.InRange(net.DecideJob(d.Inputs).Score, Scale.Min, Scale.Max);
        }
    }

    [Fact]
    public void A_hand_computed_output_matches_the_integer_arithmetic()
    {
        // No hidden contribution: the score is the output bias times the bias input, over WeightOne.
        var spec = Spec();
        var hidden = new int[spec.HiddenSize * HiveNetwork.InputCount];
        var output = new int[spec.HiddenSize + 1];
        output[spec.HiddenSize] = 50;
        var net = new HiveNetwork(spec, hidden, output);

        var d = net.Decide(Inputs(10));

        Assert.Equal(50, d.Score);
        Assert.True(d.Leave); // threshold 50 reaches 50
        Assert.All(d.Hidden, h => Assert.Equal(0, h));
    }

    [Fact]
    public void The_neutral_start_makes_every_eligible_resident_leave()
    {
        var net = HiveNetwork.Initial(Spec());

        foreach (int satisfaction in new[] { 0, 10, 19 })
        {
            var d = net.Decide(Inputs(satisfaction));
            Assert.Equal(Scale.Max, d.Score);
            Assert.True(d.Leave);
        }
    }

    [Fact]
    public void The_choice_heads_start_at_zero_and_are_named_by_their_choice()
    {
        var net = HiveNetwork.Initial(Spec());

        Assert.All(net.ShopWeights, w => Assert.Equal(0, w));
        Assert.All(net.JobWeights, w => Assert.Equal(0, w));
        Assert.Equal(HiveChoice.Shop, net.DecideShop(Inputs(50)).Choice);
        Assert.Equal(HiveChoice.Job, net.DecideJob(Inputs(50)).Choice);
    }

    [Fact]
    public void Non_integer_hive_data_is_rejected()
    {
        string json = File.ReadAllText(Path.Combine(TestData.DataDir, "hive", "network.json"))
            .Replace("\"learningRate\": 2", "\"learningRate\": 2.5");

        Assert.Throws<InvalidDataException>(() => HiveSpec.FromJson(json));
    }

    [Fact]
    public void A_spec_outside_its_range_is_rejected()
    {
        string json = File.ReadAllText(Path.Combine(TestData.DataDir, "hive", "network.json"))
            .Replace("\"hiddenSize\": 4", "\"hiddenSize\": 0");

        Assert.Throws<InvalidDataException>(() => HiveSpec.FromJson(json));
    }
}
