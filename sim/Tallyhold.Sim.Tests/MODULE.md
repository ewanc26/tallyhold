# sim/Tallyhold.Sim.Tests

**Purpose.** Headless xunit tests for the core: quantisation, the accumulator, placement and upgrade commands, the congestion and upgrade rules, the seeded determinism check, shop stock, demand and income, restocking, office staffing and income, and the shop and office events firing their rules. It also covers the hive: the network shape and all three forward passes, departure, shop and job wiring, hive-wide staffing, learning direction and clamping, zero learning rate, determinism and mid-learning saves, version 4 round trips, reading versions 1 and 3, and the version 1 save fixture (`Fixtures/save_v1.json`, written before the hive).

**Public interface.** `dotnet test sim/Tallyhold.Sim.Tests`.

**Dependencies.** `Tallyhold.Sim.Core`, and the shipped `data/` directory, which the tests load so they check real balance and rules.
