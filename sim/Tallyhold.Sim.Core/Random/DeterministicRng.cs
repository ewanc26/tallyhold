namespace Tallyhold.Sim.Core.Random;

/// <summary>
/// xorshift64* generator. Integer only, so the same seed always gives the same sequence on any platform.
/// </summary>
public sealed class DeterministicRng
{
    private ulong _state;

    public DeterministicRng(ulong seed)
    {
        _state = seed == 0 ? 0x9E3779B97F4A7C15UL : seed;
    }

    /// <summary>Internal state, included in the state hash so divergence is visible.</summary>
    public ulong State => _state;

    public ulong NextU64()
    {
        ulong x = _state;
        x ^= x >> 12;
        x ^= x << 25;
        x ^= x >> 27;
        _state = x;
        return x * 2685821657736338717UL;
    }

    /// <summary>Integer in [0, bound).</summary>
    public int Below(int bound)
    {
        if (bound <= 0) throw new ArgumentOutOfRangeException(nameof(bound));
        return (int)(NextU64() % (ulong)bound);
    }
}
