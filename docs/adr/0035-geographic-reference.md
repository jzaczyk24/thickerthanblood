# 0035. Geographic reference in text GeoJSON, outside the game

Status: Accepted (production toolchain sprint, 2026-12-23)

## Context

James's brief asks for a QGIS master project covering six neighborhoods circa 2002, with
separate layers, recorded provenance and a machine-readable export. The repository is public
and CI has no QGIS.

## Decision

- Layers are GeoJSON text files in `source/geo/layers/`, WGS84. The project is an
  uncompressed `.qgs`. No GeoPackage: it cannot be diffed or merged.
- Every feature states its basis, source and whether it is verified for 2002. Validation
  and export are standard-library Python, so they run without QGIS.
- Only openly licensed or project-made data is committed. Aerial imagery is an online layer.
- The export is reference data. No map, scene or gameplay file is generated from it.

## Consequences

Streets come from Census TIGER/Line 2002, which is period-correct but positionally rough.
Land use is today's parcel data, and features say so individually. QGIS reorders a GeoJSON file when it saves, which makes its diffs
larger than hand edits.
