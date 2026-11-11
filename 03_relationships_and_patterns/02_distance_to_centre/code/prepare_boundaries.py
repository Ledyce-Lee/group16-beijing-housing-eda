"""Project the archived DataV district outlines onto the report's kilometre grid."""
from csv import writer
from json import loads
from math import cos, pi
from pathlib import Path
from sys import argv

import numpy as np
import pandas as pd


ROOT = Path(argv[1])
SECTION = ROOT / "03_relationships_and_patterns/02_distance_to_centre"
BOUNDARIES = Path(argv[2])
RESULTS = SECTION / "results"
RADIUS = 6371.0088
CENTRE = (116.397499, 39.908722)
DETAIL = 30


def project(point):
    lon, lat = point
    degree = RADIUS * pi / 180
    return (lon - CENTRE[0]) * degree * cos(CENTRE[1] * pi / 180), (lat - CENTRE[1]) * degree


def clip_segment(start, end):
    """Clip a line segment to the square used for the detail map."""
    enter, leave = 0.0, 1.0
    for origin, target in zip(start, end):
        delta = target - origin
        if delta == 0:
            if abs(origin) > DETAIL:
                return None
            continue
        first, last = sorted(((-DETAIL - origin) / delta, (DETAIL - origin) / delta))
        enter, leave = max(enter, first), min(leave, last)
    if enter > leave:
        return None
    return tuple(
        tuple(origin + t * (target - origin) for origin, target in zip(start, end))
        for t in (enter, leave)
    )


def inside_ring(lon, lat, ring):
    """Return whether each recorded coordinate lies inside a boundary ring."""
    mask = np.zeros(len(lon), dtype=bool)
    for (left, lower), (right, upper) in zip(ring, ring[1:]):
        if upper != lower:
            crosses = (lower > lat) != (upper > lat)
            mask ^= crosses & (lon < (right - left) * (lat - lower) / (upper - lower) + left)
    return mask


features = loads(BOUNDARIES.read_text(encoding="utf-8"))["features"]
districts = {}
for feature in features:
    polygons = feature["geometry"]["coordinates"]
    if feature["geometry"]["type"] == "Polygon":
        polygons = [polygons]
    districts[feature["properties"]["name"].removesuffix("区")] = polygons
assert len(districts) == 16

rings = [[project(point) for point in ring]
         for polygons in districts.values() for polygon in polygons for ring in polygon]
points = np.array([point for ring in rings for point in ring])
minimum, maximum = points.min(axis=0), points.max(axis=0)
midpoint = (minimum + maximum) / 2
scale = min(42 / (maximum[0] - minimum[0]), 46 / (maximum[1] - minimum[1]))


def overview(point):
    return tuple((np.array(point) - midpoint) * scale + (57, 0))


with (RESULTS / "boundary_lines.csv").open("w", newline="") as stream:
    output = writer(stream)
    output.writerow(("layer", "bx", "by"))
    for ring in rings:
        for start, end in zip(ring, ring[1:]):
            clipped = clip_segment(start, end)
            if clipped:
                output.writerows((1, *point) for point in clipped)
                output.writerow((1, ".", "."))
        output.writerows((2, *overview(point)) for point in ring)
        output.writerow((2, ".", "."))
    detail_box = [(-DETAIL, -DETAIL), (-DETAIL, DETAIL), (DETAIL, DETAIL), (DETAIL, -DETAIL), (-DETAIL, -DETAIL)]
    output.writerows((3, *overview(point)) for point in detail_box)

sales = pd.read_stata(ROOT / "01_data_overview_quality/data/mark_clean.dta", columns=["district", "lon", "lat"])
sales = sales[sales.lon.between(115, 118) & sales.lat.between(38, 42)]
counts = sales.groupby(["district", "lon", "lat"], as_index=False).size()
offset_lon = counts.lon.to_numpy() - 0.0065
offset_lat = counts.lat.to_numpy() - 0.006
x_pi = pi * 3000 / 180
length = np.hypot(offset_lon, offset_lat) - 0.00002 * np.sin(offset_lat * x_pi)
angle = np.arctan2(offset_lat, offset_lon) - 0.000003 * np.cos(offset_lon * x_pi)
counts["map_lon"], counts["map_lat"] = length * np.cos(angle), length * np.sin(angle)
checked = []
for district, polygons in districts.items():
    group = counts[counts.district == district]
    matches = []
    for longitude, latitude in [("lon", "lat"), ("map_lon", "map_lat")]:
        lon, lat = group[longitude].to_numpy(), group[latitude].to_numpy()
        inside = np.zeros(len(group), dtype=bool)
        for outer, *holes in polygons:
            in_polygon = inside_ring(lon, lat, outer)
            for hole in holes:
                in_polygon &= ~inside_ring(lon, lat, hole)
            inside |= in_polygon
        matches.append(int(group.loc[inside, "size"].sum()))
    checked.append((district, int(group["size"].sum()), *matches))
checked.append(("Total", *(sum(row[i] for row in checked) for i in range(1, 4))))
with (RESULTS / "boundary_alignment.csv").open("w", newline="") as stream:
    output = writer(stream)
    output.writerow(("district", "checked_sales", "raw_same_district", "converted_same_district"))
    output.writerows(checked)
