# tools/ci

`check_core.sh` guards the simulation core. It fails the build if `Tallyhold.Sim.Core` references Godot, uses a floating-point type, or if any source file passes 400 lines.
