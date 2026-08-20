library(sf)
library(stars)
library(tmap)
##
## CSV file with point data ##
##
dane = read.csv("geostatistics/data/punkty.csv", header = TRUE, sep = ",")

point_data_sf = st_as_sf(dane, coords = c("x", "y"), crs = "EPSG:2180")
#plot(point_data_sf, main = "Punkty pomiarowe")

print(point_data_sf) #data frame along with its description
print(str(point_data_sf)) #structure of the data frame

attributes = st_drop_geometry(point_data_sf) #drop geometry column
print(head(attributes))

xy = st_coordinates(point_data_sf) #extract coordinates
print(head(xy))

print(st_bbox(point_data_sf)) #bounding box of the data frame
print(st_crs(point_data_sf)) #coordinate reference system of the data frame

##
## Vector data ##
##
border_sf = read_sf("geostatistics/data/granica.gpkg")
#plot(border_sf)

write_sf(border_sf, dsn="geostatistics/data/granica2.gpkg")

##
## Raster data ##
##

star_grid = read_stars("geostatistics/data/siatka.tif")
#plot(star_grid)

star_grid_df = as.data.frame(star_grid, xy = TRUE) #convert stars object to data frame
print(head(star_grid_df))

grid_coordinates = st_coordinates(star_grid) #extract coordinates
print(head(grid_coordinates))

srtm = read_stars("geostatistics/data/srtm.tif")
clc = read_stars("geostatistics/data/clc.tif")
joined_rasters = c(srtm, clc) #combine rasters into a single stars object
print(joined_rasters)

write_stars(star_grid, dsn="geostatistics/data/nowa_siatka.tif")

##
## Data Visualisation
##
map <- tm_shape(joined_rasters) +
  tm_raster(col = "srtm.tif", col.scale=tm_scale_continuous(), col.legend = tm_legend(title = "[m npm]")) +
  tm_shape(border_sf) +
  tm_borders() +
  tm_shape(point_data_sf) +
  tm_dots() +
  tm_scalebar(position = tm_pos_in("left", "bottom")) +
  tm_compass(position = tm_pos_in("left", "top")) +
  tm_layout(legend.position = tm_pos_out("right", "top")) +
  tmap_options(component.autoscale = FALSE)


print(map)

tmap_save(
  tm = map, 
  filename = "geostatistics/maps/elevation_map.png", 
  width = 2400, 
  height = 1800, 
  dpi = 300
)