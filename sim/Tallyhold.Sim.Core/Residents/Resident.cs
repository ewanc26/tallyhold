using Tallyhold.Sim.Core.Quantise;

namespace Tallyhold.Sim.Core.Residents;

/// <summary>A resident who lives on a home floor.</summary>
public sealed class Resident
{
    public Resident(int id, int homeFloorId, int startingSatisfaction)
    {
        Id = id;
        HomeFloorId = homeFloorId;
        Satisfaction = new Gauge(startingSatisfaction);
    }

    public int Id { get; }
    public int HomeFloorId { get; }
    public Gauge Satisfaction { get; }
}
