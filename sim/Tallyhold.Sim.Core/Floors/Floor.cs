namespace Tallyhold.Sim.Core.Floors;

/// <summary>
/// A built floor. Kind is a key in the balance file's floor table, or the id of a shop type under data/shops.
/// Jobs is the number of posts an office offers, and Shop holds stock and demand. Each is zero or null otherwise.
/// </summary>
public sealed class Floor
{
    public Floor(int id, string kind, int capacity, int jobs, ShopState? shop = null)
    {
        Id = id;
        Kind = kind;
        Capacity = capacity;
        Jobs = jobs;
        Shop = shop;
    }

    public int Id { get; }
    public string Kind { get; }
    public int Capacity { get; }
    public int Jobs { get; }
    public ShopState? Shop { get; }
    public bool IsShop => Shop is not null;
    public bool IsOffice => Jobs > 0;
}
