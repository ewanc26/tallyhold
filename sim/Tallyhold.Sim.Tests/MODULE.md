# sim/Tallyhold.Sim.Tests

**Purpose.** Headless xunit tests for the core: quantisation, the accumulator, placement and upgrade commands, the congestion and upgrade rules, the seeded determinism check, shop stock, demand and income, restocking, office staffing and income, and the shop and office events firing their rules.

**Public interface.** `dotnet test sim/Tallyhold.Sim.Tests`.

**Dependencies.** `Tallyhold.Sim.Core`, and the shipped `data/` directory, which the tests load so they check real balance and rules.
