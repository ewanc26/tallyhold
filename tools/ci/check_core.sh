#!/usr/bin/env bash
# Guards the simulation core (brief sections 6.2 and 7.6):
#  1. Tallyhold.Sim.Core must not reference Godot.
#  2. Core gameplay code must contain no floating-point types.
#  3. No source file may exceed 400 lines (brief: split at 400, aim for 300).
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
core="$root/sim/Tallyhold.Sim.Core"
status=0

if grep -R -n -i "godot" "$core" --include='*.cs' --include='*.csproj' --exclude-dir=bin --exclude-dir=obj; then
  echo "FAIL: Tallyhold.Sim.Core references Godot" >&2
  status=1
fi

if grep -R -n -E '\b(float|double|decimal|Single|Double|Decimal)\b' "$core" --include='*.cs' --exclude-dir=bin --exclude-dir=obj; then
  echo "FAIL: floating-point type in simulation core" >&2
  status=1
fi

while IFS= read -r file; do
  lines=$(wc -l < "$file")
  if [ "$lines" -gt 400 ]; then
    echo "FAIL: $file has $lines lines (limit 400)" >&2
    status=1
  fi
done < <(find "$root/sim" "$root/godot/scripts" "$root/godot/scenes" -type f \( -name '*.cs' -o -name '*.gd' \) -not -path '*/bin/*' -not -path '*/obj/*')

if [ "$status" -eq 0 ]; then echo "core checks passed"; fi
exit "$status"
