#!/bin/sh
# The level generators must still compile. They run with -s, before the
# autoloads exist, so a class they use that names GameState breaks them
# without any test noticing. Run from the project root.
GODOT="${GODOT:-godot}"
status=0
for name in 150th_street bodega clothing_shop freddys_corner neighborhood pizzeria prologue \
		queens_streets street_art whitestone; do
	out=$("$GODOT" --headless --path . --check-only -s "res://tools/build_$name.gd" 2>&1) || status=1
	if printf '%s' "$out" | grep -q 'SCRIPT ERROR'; then
		printf 'tools/build_%s.gd does not compile:\n%s\n' "$name" "$out"
		status=1
	fi
done
[ "$status" = 0 ] && echo "levels: the generators compile"
exit $status
