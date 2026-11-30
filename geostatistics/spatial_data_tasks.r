library(sf)
library(stars)
library(ggplot2)
library(tmap)
library(gstat)
library(dplyr)
library(dismo)
library(spatstat)

dane = read.csv("geostatistics/data/punkty.csv", header = TRUE, sep = ",")
points = st_as_sf(dane, coords = c("x", "y"), crs = "EPSG:2180")
border = read_sf("geostatistics/data/granica.gpkg")

#1
# 1. Plotting in EPSG:2180 (Projected / Metric)
tmap_mode("plot")

map1 <- tm_shape(border) +
    tm_polygons(fill = "gray95", col = "black") +
    tm_shape(points) +
    tm_symbols(
      fill = "ndvi", 
      fill.scale = tm_scale_intervals(values = "viridis", n = 10),
      size = 0.5
    ) +
    tm_scalebar(position = tm_pos_in("left", "bottom")) +
    tm_layout(legend.position = tm_pos_out("right", "center"))

print(map1)

# Save high-res map
tmap_save(map1, filename = "geostatistics/maps/ndvi_distribution.png", width = 2400, height = 1800, dpi = 300)

# 2. Plotting in EPSG:4326 (Geographic / Degrees)
border4326 <- st_transform(border, crs = "EPSG:4326")
points4326 <- st_transform(points, crs = "EPSG:4326")

map2 <- tm_shape(border4326) +
    tm_polygons(fill = "gray95", col = "black") +
    tm_shape(points4326) +
    tm_symbols(
      fill = "ndvi", 
      fill.scale = tm_scale_intervals(values = "viridis", n = 10),
      size = 0.5
    ) +
    tm_scalebar(position = tm_pos_in("left", "bottom")) +
    tm_layout(legend.position = tm_pos_out("right", "center"))

print(map2)

#3
data = read.csv("geostatistics/data/punkty_pref.csv", header=TRUE, sep=",")
points_pref = st_as_sf(data, coords = c("x", "y"), crs = "EPSG:2180")
tmap_mode("plot")

map_random <- tm_shape(border) + tm_polygons() + 
  tm_shape(points) + tm_dots(col = "blue", size = 0.2) + 
  tm_title("Zbiór: punkty")

map_pref <- tm_shape(border) + tm_polygons() + 
  tm_shape(points_pref) + tm_dots(col = "red", size = 0.2) + 
  tm_title("Zbiór: punkty_pref")

print(tmap_arrange(map_random, map_pref, ncol = 2))

points_inside <- st_intersection(points, border)
points_pref_inside <- st_intersection(points_pref, border)

window <- as.owin(border)
ppp_points <- as.ppp(st_coordinates(points_inside), W = window)
ppp_pref   <- as.ppp(st_coordinates(points_pref_inside), W = window)

cat("Liczba punktów w oknie (losowe):", ppp_points$n, "\n")
cat("Liczba punktów w oknie (preferencyjne):", ppp_pref$n, "\n")

print(mean(nndist(ppp_points)))
print(mean(nndist(ppp_pref)))

#4
points_pref_clean <- points_pref %>% filter(!is.na(srtm))

mean_naive <- mean(points_pref_clean$srtm)
cat(sprintf("Średnia arytmetyczna (prosta): %.3f\n", mean_naive))

# 1. Generowanie poligonów Voronoi
voronoi <- st_voronoi(st_combine(points_pref_clean)) %>% 
  st_collection_extract("POLYGON") %>% 
  st_sf()

# 2. Przypisanie CRS i przycięcie do granic obszaru
st_crs(voronoi) <- st_crs(border)
voronoi_clipped <- st_intersection(voronoi, border)

# 3. Połączenie poligonów z wartościami punktów (spatial join)
voronoi_joined <- st_join(voronoi_clipped, points_pref_clean)

# 4. Obliczenie powierzchni poligonów (wąg) i średniej ważonej
voronoi_joined$area <- as.numeric(st_area(voronoi_joined))

mean_polygonal <- weighted.mean(voronoi_joined$srtm, w = voronoi_joined$area, na.rm = TRUE)
cat(sprintf("Średnia ważona poligonalna (Voronoi): %.3f\n", mean_polygonal))

# Tworzenie funkcji do obliczania średniej ważonej komórkowo dla podanego rozmiaru oczka (cell_size)
get_cell_declustered_mean <- function(pts, cell_size) {
  # Utworzenie siatki dla obszaru danych
  grid <- st_make_grid(pts, cellsize = cell_size) %>% st_sf()
  grid$cell_id <- 1:nrow(grid)
  
  # Przypisanie punktom identyfikatora komórki
  pts_grid <- st_join(pts, grid)
  
  # Liczba punktów w poszczególnych komórkach
  cell_counts <- pts_grid %>% 
    group_by(cell_id) %>% 
    summarise(n_pts = n()) %>% 
    st_drop_geometry()
  
  # Przypisanie wag (1 / n_pts w danej komórce)
  pts_weighted <- pts_grid %>% 
    left_join(cell_counts, by = "cell_id") %>% 
    mutate(weight = 1 / n_pts)
  
  # Średnia ważona
  weighted.mean(pts_weighted$srtm, w = pts_weighted$weight, na.rm = TRUE)
}

# Testowanie różnych rozmiarów oczka siatki (w metrach dla EPSG:2180)
cell_sizes <- c(250, 500, 1000, 2000, 3000, 5000)

results_grid <- data.frame(
  cell_size = cell_sizes,
  mean_srtm = sapply(cell_sizes, function(s) get_cell_declustered_mean(points_pref_clean, s))
)

print(results_grid)

# Wykres zmian średniej w zależności od rozmiaru komórki
plot(results_grid$cell_size, results_grid$mean_srtm, type = "b", pch = 19, col = "darkgreen",
     xlab = "Rozmiar oczka siatki [m]", ylab = "Średnia ważona srtm",
     main = "Wpływ rozmiaru oczka siatki w rozgrupowaniu komórkowym")
abline(h = mean_naive, col = "red", lty = 2, lwd = 2) # Średnia zwykła
abline(h = mean_polygonal, col = "blue", lty = 3, lwd = 2) # Średnia poligonalna
legend("topright", legend = c("Cell declustering", "Średnia arytmetyczna", "Średnia poligonalna"),
       col = c("darkgreen", "red", "blue"), lty = c(1, 2, 3), pch = c(19, NA, NA))