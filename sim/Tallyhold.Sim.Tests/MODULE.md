# sim/Tallyhold.Sim.Tests

**Purpose.** Headless xunit tests for the core: quantisation, the accumulator, placement and upgrade commands, the congestion and upgrade rules, and the seeded determinism check.

**Public interface.** `dotnet test sim/Tallyhold.Sim.Tests`.

**Dependencies.** `Tallyhold.Sim.Core`, and the shipped `data/` directory, which the tests load so they check real balance and rules.
