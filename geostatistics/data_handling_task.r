library(sf)
library(stars)
library(tmap)
#1
point_data = read.csv("geostatistics/data/punkty_ndvi.csv")
points_sf = st_as_sf(point_data, coords = c("x", "y"))
coordinates = st_coordinates(points_sf)
attribute_ndvi = st_drop_geometry(points_sf)
#2
png(file="geostatistics/maps/ndvi_points.png")
map <- plot(points_sf)
dev.off()
#3
write_sf(points_sf, dsn="geostatistics/data/ndvi_p.gpkg")
write_sf(points_sf, dsn="geostatistics/data/ndvi_p.shp")
#4
ndvi_shp = read_sf("geostatistics/data/ndvi_p.shp")
print(table(st_geometry_type(ndvi_shp)))
cat("Attributes: " ,length(st_drop_geometry(ndvi_shp)), "\n")
print("Coordinate System:")
print(st_crs(ndvi_shp))
#5
ndvi_shp = st_set_crs(ndvi_shp, value="EPSG:2180")
#6
srtm_raster = read_stars("geostatistics/data/srtm.tif")
print(srtm_raster)
plot(srtm_raster)
#7
if (st_crs(ndvi_shp) != st_crs(srtm_raster)) {
    ndvi_shp <- st_transform(ndvi_shp, crs = st_crs(srtm_raster))
}

ndvi_shp$raster_val <- st_extract(srtm_raster, ndvi_shp)[[1]]

print(head(ndvi_shp))

#8
tmap_options(component.autoscale = FALSE)
ndvi_shp <- ndvi_shp[!is.na(ndvi_shp$raster_val), ]
map <- tm_shape(srtm_raster) +
  tm_raster(
    col = "srtm.tif", 
    col.scale = tm_scale_continuous(), 
    col.legend = tm_legend(title = "[m npm]")
  ) +
  tm_shape(ndvi_shp) +
  # Use col instead of fill for tm_dots:
  tm_dots(
    fill = "raster_val", 
    fill.scale = tm_scale_continuous(values = "brewer.yl_or_rd"),
    fill.legend = tm_legend(title = "Point Elevation [m]"),
  ) +
  tm_scalebar(position = tm_pos_in("left", "bottom")) +
  tm_compass(position = tm_pos_in("left", "top")) +
  tm_layout(legend.position = tm_pos_in("right", "top")) +
  tmap_options(component.autoscale = FALSE)

print(map)



