#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
"$GODOT" --path godot -s res://tests/windowed_state.gd -- --phase=save
"$GODOT" --path godot -s res://tests/windowed_state.gd -- --phase=load
"$GODOT" --path godot -s res://tests/windowed_state.gd -- --phase=save_fullscreen
"$GODOT" --path godot -s res://tests/windowed_state.gd -- --phase=load_fullscreen
"$GODOT" --path godot -s res://tests/windowed_state.gd -- --phase=panel_fullscreen
"$GODOT" --path godot -s res://tests/windowed_state.gd -- --phase=resize
"$GODOT" --path godot -s res://tests/windowed_state.gd -- --phase=native_fullscreen
"$GODOT" --path godot -s res://tests/windowed_state.gd -- --phase=shortcut
