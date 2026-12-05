namespace Tallyhold.Sim.Core.Floors;

/// <summary>A built floor. Kind is a key in the balance file's floor table.</summary>
public sealed record Floor(int Id, string Kind, int Capacity);
