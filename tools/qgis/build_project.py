#!/usr/bin/env python3
"""Writes source/geo/queens_2002.qgs from the layer files. Needs QGIS's Python.

    tools/ttb.sh qgis project            (run again after adding a layer)
    tools/ttb.sh qgis project --preview DIR   also draws one PNG per area into DIR

On macOS set QGIS_PYTHON=/Applications/QGIS.app/Contents/MacOS/bin/python3 if the
default is not found. Editing features in QGIS saves to the GeoJSON files directly;
this script is only for the project file itself (styles, groups, basemaps).
"""
import os
import sys

from qgis.core import (QgsApplication, QgsCategorizedSymbolRenderer, QgsCoordinateReferenceSystem,
                       QgsCoordinateTransform, QgsFillSymbol, QgsLineSymbol, QgsMapRendererParallelJob,
                       QgsMapSettings, QgsMarkerSymbol, QgsPalLayerSettings, QgsProject,
                       QgsRasterLayer, QgsRectangle, QgsReferencedRectangle, QgsRendererCategory,
                       QgsSingleSymbolRenderer, QgsTextBufferSettings, QgsTextFormat, QgsVectorLayer,
                       QgsVectorLayerSimpleLabeling, Qgis)
from qgis.PyQt.QtCore import QSize
from qgis.PyQt.QtGui import QColor

import geo

PROJECT = geo.project_path()
TITLES = {
    "story_locations": "Story-critical locations", "substory_locations": "Substory locations",
    "arrivals_departures": "Arrival and departure points", "landmarks": "Major landmarks",
    "reference_locations": "Environmental reference locations", "transportation": "Transportation",
    "boundaries": "Playable boundaries", "land_use": "Residential and commercial blocks (today's lots)",
    "streets": "Streets and rail, 2002 (Census TIGER/Line)"}
MARKERS = {"story_locations": ("#c0392b", "star", "4"), "substory_locations": ("#e67e22", "diamond", "3"),
           "arrivals_departures": ("#27ae60", "arrow", "3.5"), "landmarks": ("#8e44ad", "circle", "3"),
           "reference_locations": ("#2980b9", "cross_fill", "3"), "transportation": ("#111111", "square", "2.6")}
LAND = {"commercial": "#66f39c12", "mixed": "#66d35400", "residential": "#4427ae60",
        "industrial": "#557f8c8d", "public": "#553498db", "open_space": "#66145a32",
        "transport_utility": "#44636e72", "parking": "#33636e72", "vacant": "#33d5b60a",
        "unknown": "#22000000"}
# Remote rasters: nothing is downloaded into the repository. {-y} because NYC serves TMS rows.
BASEMAPS = [("NYC aerial photo 2001-2002 (CC BY 4.0, City of New York)",
             "https://maps.nyc.gov/tms/1.0.0/photo/2001-2/%7Bz%7D/%7Bx%7D/%7B-y%7D.png8", True),
            ("NYC aerial photo 1996",
             "https://maps.nyc.gov/tms/1.0.0/photo/1996/%7Bz%7D/%7Bx%7D/%7B-y%7D.png8", False),
            ("OpenStreetMap, today (not 2002)",
             "https://tile.openstreetmap.org/%7Bz%7D/%7Bx%7D/%7By%7D.png", False)]


def style(layer, key):
    if key in MARKERS:
        color, shape, size = MARKERS[key]
        symbol = QgsMarkerSymbol.createSimple({"name": shape, "color": color, "size": size,
                                               "outline_color": "#ffffff"})
        layer.setRenderer(QgsSingleSymbolRenderer(symbol))
    elif key == "streets":
        layer.setRenderer(QgsSingleSymbolRenderer(QgsLineSymbol.createSimple(
            {"line_color": "#8a8a8a", "line_width": "0.35"})))
    elif key == "boundaries":
        layer.setRenderer(QgsSingleSymbolRenderer(QgsFillSymbol.createSimple(
            {"style": "no", "outline_color": "#c0392b", "outline_width": "0.8"})))
    elif key == "land_use":
        cats = [QgsRendererCategory(k, QgsFillSymbol.createSimple({"color": v, "outline_style": "no"}), k)
                for k, v in LAND.items()]
        layer.setRenderer(QgsCategorizedSymbolRenderer("kind", cats))
    if key in ("boundaries", "story_locations", "landmarks", "arrivals_departures"):
        text = QgsTextFormat()
        text.setSize(8)
        halo = QgsTextBufferSettings()
        halo.setEnabled(True)
        text.setBuffer(halo)
        labels = QgsPalLayerSettings()
        labels.fieldName = "name"
        labels.setFormat(text)
        layer.setLabeling(QgsVectorLayerSimpleLabeling(labels))
        layer.setLabelsEnabled(True)


def build(project):
    project.clear()
    project.setTitle("Thicker Than Blood: Queens, 2002")
    project.setCrs(QgsCoordinateReferenceSystem("EPSG:3857"))
    project.setFilePathStorage(Qgis.FilePathType.Relative)
    project.setFileName(PROJECT)
    root = project.layerTreeRoot()
    layers = []
    for key in geo.LAYERS:
        layer = QgsVectorLayer(geo.layer_path(key), TITLES[key], "ogr")
        if not layer.isValid():
            sys.exit(f"cannot open {geo.layer_path(key)}")
        layer.setCrs(QgsCoordinateReferenceSystem("EPSG:4326"))
        style(layer, key)
        project.addMapLayer(layer, False)
        root.addLayer(layer)
        layers.append(layer)
    group = root.addGroup("Basemaps (online)")
    for title, url, visible in BASEMAPS:
        raster = QgsRasterLayer(f"type=xyz&zmin=0&zmax=20&url={url}", title, "wms")
        project.addMapLayer(raster, False)
        group.addLayer(raster).setItemVisibilityChecked(visible)
    crs = QgsCoordinateReferenceSystem("EPSG:3857")
    wgs = QgsCoordinateTransform(QgsCoordinateReferenceSystem("EPSG:4326"), crs, project)
    extent = wgs.transformBoundingBox(layers[list(geo.LAYERS).index("boundaries")].extent())
    project.viewSettings().setDefaultViewExtent(QgsReferencedRectangle(extent, crs))
    for area in geo.PLAYABLE:
        for f in geo.load("boundaries")["features"]:
            p = f["properties"]
            if p["area"] == area and p["kind"] == "playable_boundary":
                add_bookmark(project, p["name"], wgs, f["geometry"], crs)
    return layers, wgs


def area_rect(wgs, geometry):
    pts = list(geo.points(geometry["coordinates"]))
    rect = QgsRectangle(min(p[0] for p in pts), min(p[1] for p in pts),
                        max(p[0] for p in pts), max(p[1] for p in pts))
    out = wgs.transformBoundingBox(rect)
    out.scale(1.25)
    return out


def add_bookmark(project, name, wgs, geometry, crs):
    from qgis.core import QgsBookmark
    mark = QgsBookmark()
    mark.setId(name)
    mark.setName(name)
    mark.setExtent(QgsReferencedRectangle(area_rect(wgs, geometry), crs))
    project.bookmarkManager().addBookmark(mark)


def preview(folder, layers, wgs):
    os.makedirs(folder, exist_ok=True)
    for f in geo.load("boundaries")["features"]:
        if f["properties"]["kind"] != "playable_boundary":
            continue
        settings = QgsMapSettings()
        settings.setLayers(layers)
        settings.setDestinationCrs(QgsCoordinateReferenceSystem("EPSG:3857"))
        settings.setOutputSize(QSize(1000, 800))
        settings.setBackgroundColor(QColor("white"))
        settings.setExtent(area_rect(wgs, f["geometry"]))
        job = QgsMapRendererParallelJob(settings)
        job.start()
        job.waitForFinished()
        job.renderedImage().save(os.path.join(folder, f["properties"]["area"] + ".png"))


def main():
    app = QgsApplication([], False)
    app.initQgis()
    project = QgsProject.instance()
    layers, wgs = build(project)
    if not project.write(PROJECT):
        sys.exit("could not write the project")
    stable = list(geo.LAYERS) + ["basemap_%d" % i for i in range(len(BASEMAPS))]
    ids = [x.layerId() for x in project.layerTreeRoot().findLayers()]
    geo.scrub(dict(zip(ids, stable)))
    if "--preview" in sys.argv:
        preview(sys.argv[sys.argv.index("--preview") + 1], layers, wgs)
    print("wrote", os.path.relpath(PROJECT, geo.ROOT))
    project.clear()
    app.exitQgis()


if __name__ == "__main__":
    main()
