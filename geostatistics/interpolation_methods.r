library(sf)
library(stars)
library(gstat)
library(tmap)
library(dismo)
library(fields)
dane = read.csv("geostatistics/data/punkty.csv", header = TRUE, sep = ",")
points = st_as_sf(dane, coords = c("x", "y"), crs = "EPSG:2180")
border = read_sf("geostatistics/data/granica.gpkg")
star_grid = read_stars("geostatistics/data/siatka.tif")

#Creating an interpolation grid
#regular grid
regular_grid <- st_bbox(points)
print(regular_grid)
new_grid = st_as_stars(regular_grid,dx = 500,dy = 500)
new_grid = st_set_crs(new_grid, "EPSG:2180")

visual <- tm_shape(new_grid) +
    tm_raster(col.legend = tm_legend_hide()) +
    tm_shape(points) +
    tm_dots()

print(visual)
#Deterministic models
#Voronoi Diagram
vor <- voronoi(st_coordinates(points))
vor <- st_as_sf(vor)
vor$temp <- points$temp

visual <- tm_shape(vor) +
    tm_polygons(fill = "temp", fill.legend = tm_legend("Voronoi Diagram: Temperature"), fill.scale = tm_scale_intervals(values="-spectral"))+
    tm_layout(legend.outside = TRUE)

print(visual)

#Inverse Distance Weighted (IDW)
points_clean <- points %>% dplyr::filter(!is.na(temp))
idw_intp <- gstat::idw(temp ~ 1, locations = points_clean, newdata = star_grid, idp = 2)
visual <- tm_shape(idw_intp) +
    tm_raster(col = "var1.pred", col.legend= tm_legend(title="IDP"), col.scale=tm_scale_continuous(values = "-spectral", n=10)) +
    tm_layout(legend.outside = TRUE)
print(visual)
#Polynomials
#Splines