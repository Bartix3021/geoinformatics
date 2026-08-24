library(sf)
library(stars)
library(ggplot2)
library(tmap)
library(gstat)
library(dplyr)
library(dismo)

dane = read.csv("geostatistics/data/punkty.csv", header = TRUE, sep = ",")
points = st_as_sf(dane, coords = c("x", "y"), crs = "EPSG:2180")
border = read_sf("geostatistics/data/granica.gpkg")

#tmap_mode("view")
tmap_mode("plot")
map <- tm_shape(border) +
    tm_polygons() +
    tm_shape(points) +
    tm_symbols(fill = "temp", fill.scale = tm_scale_intervals(values = "brewer.yl_or_rd", n=10)) +
    tm_scale(10) +
    tm_layout(legend.outside = TRUE)

print(map)

tmap_save(
  tm = map, 
  filename = "geostatistics/maps/temp_distribution.png", 
  width = 2400, 
  height = 1800, 
  dpi = 300
)

#st_sample for sampling

#Polygonal Declustering
data = read.csv("geostatistics/data/punkty_pref.csv", header=TRUE, sep=",")
punkty_pref = st_as_sf(data, coords = c("x", "y"), crs = "EPSG:2180")
punkty_pref$id = 1:nrow(punkty_pref)
v = st_as_sf(voronoi(as(punkty_pref, "Spatial")))
v$pow = as.numeric(st_area(v))
v$waga_rp = v$pow / sum(v$pow) * nrow(punkty_pref)
v_df = st_drop_geometry(v[c("id", "waga_rp")])
punkty_pref = merge(punkty_pref, v_df, by = "id")

map <- tm_shape(v) +
    tm_polygons(fill = "temp", fill.scale = tm_scale_intervals(values = "brewer.yl_or_rd", n=10)) +
    tm_shape(punkty_pref) +
    tm_dots() +
    tm_layout(legend.outside = TRUE)

print(map)

tmap_save(
  tm = map, 
  filename = "geostatistics/maps/temp_triangularized.png", 
  width = 2400, 
  height = 1800, 
  dpi = 300
)

srednia_wazona_rp = mean(punkty_pref$temp * punkty_pref$waga_rp, na.rm = TRUE)

#Cell declustering
siatka_n = st_make_grid(border, cellsize = 500)
siatka_n = st_as_sf(siatka_n)
punkty_pref$liczebnosc = 0
st_crs(siatka_n) = st_crs(punkty_pref)
siatka_nr = aggregate(punkty_pref["liczebnosc"], by = siatka_n, FUN = length)
punkty_pref$liczebnosc = NULL
punkty_pref = st_join(punkty_pref, siatka_nr)
punkty_pref$waga_rk = ((1 / punkty_pref$liczebnosc) /
sum(!is.na(siatka_nr$liczebnosc))) *
nrow(punkty_pref)

map <- tm_shape(siatka_nr) +
    tm_polygons(fill = "liczebnosc", fill.scale = tm_scale_intervals(values = "brewer.yl_or_rd", n=10)) +
    tm_shape(punkty_pref) +
    tm_dots() +
    tm_layout(legend.outside = TRUE)

print(map)

tmap_save(
  tm = map, 
  filename = "geostatistics/maps/temp_cell_clustered.png", 
  width = 2400, 
  height = 1800, 
  dpi = 300
)