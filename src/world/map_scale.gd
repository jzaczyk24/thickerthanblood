class_name MapScale
extends RefCounted
## How large map art is drawn (ADR 0028, James, playtest 02). Sprites are
## scaled about their feet (their node origin), with nearest filtering. Not
## dialogue portraits, battle sprites or UI.

## People on the map, what they carry, and pets.
const CHARACTER: float = 1.25
## Cars in the world, against the art at its own size (1.0 in the comparison
## renders: the 1990 sedan 166x60, the 2002 sedan 123x68 as drawn).
const VEHICLE: float = 1.6
