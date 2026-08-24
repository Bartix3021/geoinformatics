library(sf)
library(stars)
library(ggplot2)
data = read.csv("geostatistics/data/punkty_pref.csv", header=TRUE, sep=",")
punkty_pref = st_as_sf(data, coords = c("x", "y"), crs = "EPSG:2180")
#1
cat("Feature count: ", length(punkty_pref), "\n")
cat("Observation count: ", length(punkty_pref$temp), "\n")
#2
print(summary(punkty_pref$ndvi))
print(median(punkty_pref$ndvi, na.rm=TRUE))
print(mean(punkty_pref$ndvi, na.rm=TRUE))
print(min(punkty_pref$ndvi, na.rm=TRUE))
print(max(punkty_pref$ndvi, na.rm=TRUE))
print(sd(punkty_pref$ndvi, na.rm=TRUE))
#3
print(ggplot(punkty_pref, aes(ndvi)) + geom_histogram())
#4
ndvi_clean <- na.omit(punkty_pref$ndvi)
prob_ndvi <- mean(ndvi_clean > 0.4)
print(prob_ndvi)
#5
res <- cor(punkty_pref$ndvi, punkty_pref$savi, method="spearman", use="complete.obs")
print(res)
#6
punkty_pref$clc = as.factor(punkty_pref$clc)
print(ggplot(punkty_pref, aes(x=clc, y=ndvi)) + geom_boxplot())

#7
punkty_pref$log_ngz = log(punkty_pref$ndvi)
print(ggplot(punkty_pref, aes(ndvi)) + geom_density())
print(ggplot(punkty_pref, aes(log_ngz)) + geom_density())
