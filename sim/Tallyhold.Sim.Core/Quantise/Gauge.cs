namespace Tallyhold.Sim.Core.Quantise;

/// <summary>
/// A 0 to 100 stat with a hidden full-precision accumulator (brief section 9, option b).
/// Changes accumulate at integer precision. Readers see the quantised value, so small
/// changes are not lost to rounding: +4 twice on 50 reads 50 then 60.
/// </summary>
public sealed class Gauge
{
    public Gauge(int raw)
    {
        Raw = Scale.Clamp(raw);
    }

    /// <summary>Hidden accumulator, 0 to 100 at full integer precision. Used for saves and hashing.</summary>
    public int Raw { get; private set; }

    /// <summary>The value rules and the UI read.</summary>
    public int Value => Scale.Quantise(Raw);

    public void Add(int delta) => Raw = Scale.Clamp(Raw + delta);
}
