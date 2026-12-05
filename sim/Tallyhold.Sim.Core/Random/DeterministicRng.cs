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

    /// <summary>
    /// Restores a generator from a saved state. Zero is the one state xorshift cannot leave, so it is rejected
    /// rather than replaced: a save that holds zero was not written by this game.
    /// </summary>
    public static DeterministicRng FromState(ulong state)
    {
        if (state == 0) throw new ArgumentOutOfRangeException(nameof(state), "xorshift state must not be zero");
        return new DeterministicRng(state); // a non-zero seed is kept as the state unchanged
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
