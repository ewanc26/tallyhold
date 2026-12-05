namespace Tallyhold.Sim.Core.Quantise;

/// <summary>
/// The base-ten integer scale from brief section 6.1.
/// Values 0 to 10 are exact. Above 10, values round to the nearest 10 with ties going up.
/// </summary>
public static class Scale
{
    public const int Min = 0;
    public const int Max = 100;

    public static int Clamp(int raw) => Math.Clamp(raw, Min, Max);

    public static int Quantise(int raw)
    {
        int v = Clamp(raw);
        return v <= 10 ? v : (v + 5) / 10 * 10;
    }
}
