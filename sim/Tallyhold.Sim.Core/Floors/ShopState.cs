using Tallyhold.Sim.Core.Quantise;

namespace Tallyhold.Sim.Core.Floors;

/// <summary>The mutable state of a shop floor: how much it has to sell, and how many people want it.</summary>
public sealed class ShopState
{
    public ShopState(int stock, int demand)
    {
        Stock = new Gauge(stock);
        Demand = new Gauge(demand);
    }

    public Gauge Stock { get; }
    public Gauge Demand { get; }
}
