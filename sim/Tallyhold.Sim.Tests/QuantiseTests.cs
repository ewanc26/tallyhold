using Tallyhold.Sim.Core.Quantise;
using Xunit;

namespace Tallyhold.Sim.Tests;

public class QuantiseTests
{
    [Theory]
    [InlineData(0, 0)]
    [InlineData(5, 5)]
    [InlineData(10, 10)]
    [InlineData(11, 10)]
    [InlineData(14, 10)]
    [InlineData(15, 20)]
    [InlineData(94, 90)]
    [InlineData(95, 100)]
    [InlineData(100, 100)]
    [InlineData(-5, 0)]
    [InlineData(150, 100)]
    public void Quantise_follows_the_base_ten_rule(int raw, int expected)
    {
        Assert.Equal(expected, Scale.Quantise(raw));
    }

    [Fact]
    public void Gauge_accumulates_small_changes_at_full_precision()
    {
        var g = new Gauge(50);
        g.Add(4);
        Assert.Equal(54, g.Raw);
        Assert.Equal(50, g.Value);

        g.Add(4);
        Assert.Equal(58, g.Raw);
        Assert.Equal(60, g.Value);
    }

    [Fact]
    public void Gauge_clamps_to_zero_and_one_hundred()
    {
        var g = new Gauge(98);
        g.Add(50);
        Assert.Equal(100, g.Raw);
        g.Add(-500);
        Assert.Equal(0, g.Raw);
    }
}
