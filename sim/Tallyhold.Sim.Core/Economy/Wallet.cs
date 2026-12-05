namespace Tallyhold.Sim.Core.Economy;

/// <summary>The single currency, coins. Whole 64-bit integers only.</summary>
public sealed class Wallet
{
    public Wallet(long coins)
    {
        Coins = Math.Max(0, coins);
    }

    public long Coins { get; private set; }

    public void Earn(long amount)
    {
        if (amount < 0) throw new ArgumentOutOfRangeException(nameof(amount));
        Coins += amount;
    }

    public bool TrySpend(long amount)
    {
        if (amount < 0 || amount > Coins) return false;
        Coins -= amount;
        return true;
    }

    /// <summary>Signed change used by rule effects. The balance never drops below zero.</summary>
    public void Adjust(long delta)
    {
        Coins = Math.Max(0, Coins + delta);
    }
}
