namespace Tallyhold.Sim.Core.Floors;

/// <summary>
/// A built floor. Kind is a key in the balance file's floor table, or the id of a shop type under data/shops.
/// Shop floors carry a ShopState; every other floor has none.
/// </summary>
public sealed class Floor
{
    public Floor(int id, string kind, int capacity, ShopState? shop = null)
    {
        Id = id;
        Kind = kind;
        Capacity = capacity;
        Shop = shop;
    }

    public int Id { get; }
    public string Kind { get; }
    public int Capacity { get; }
    public ShopState? Shop { get; }
    public bool IsShop => Shop is not null;
}
