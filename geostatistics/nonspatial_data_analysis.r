library(sf)
library(stars)
library(ggplot2)
library(gstat)
library(dplyr)

dane = read.csv("geostatistics/data/punkty.csv", header = TRUE, sep = ",")
points = st_as_sf(dane, coords = c("x", "y"), crs = "EPSG:2180")
border = read_sf("geostatistics/data/granica.gpkg")

print(summary(points)) #descriptive numerical statistics for each feature

#median
print(median(points$temp, na.rm=TRUE))
#mean
print(mean(points$temp, na.rm=TRUE))
#min
print(min(points$temp, na.rm=TRUE))
#max
print(max(points$temp, na.rm=TRUE))
#standard deviation
print(sd(points$temp, na.rm=TRUE))
#group count
print(table(points$clc))

#histogram
print(ggplot(points, aes(temp)) + geom_histogram())
#density estimator
print(ggplot(points, aes(temp)) + geom_density())
#quantile-quantile graph
print(ggplot(points, aes(sample = temp)) + geom_qq())
#cumulative distribution function (CDF)
print(ggplot(points, aes(temp)) + stat_ecdf())
#bar plot
print(ggplot(points, aes(clc)) + geom_bar())


#correlation coefficient
print(cor(points$temp, points$ndvi, method="spearman", use="complete.obs"))
print(ggplot(points, aes(temp, ndvi)) + geom_point())
print(cor.test(points$temp, points$ndvi, method = "spearman", exact=FALSE))

#box chart
points$clc = as.factor(points$clc)
print(ggplot(points, aes(x=clc, y=temp)) + geom_boxplot())

#analysis of variance - ANOVA
aov_test = aov(temp ~ clc, data = points)
print(summary(aov_test))

#for multiple comparisons -> TukeyHSD()
tukey = TukeyHSD(aov_test, "clc")
print(plot(tukey, las=1))

#Shapiro test
print(shapiro.test(points$temp))
#logaritmization
points$log_tpz = log(points$temp)
print(ggplot(points, aes(log_tpz)) + geom_density())

#Yamamoto inverse transformation
points_clean <- points %>% 
  filter(!is.na(log_tpz))

vario <- variogram(log_tpz ~ 1, locations = points_clean)
model <- fit.variogram(vario, vgm(model = "Sph", nugget = 0.5))
star_grid <- read_stars("geostatistics/data/siatka.tif")
ok <- krige(log_tpz ~ 1, locations = points_clean, newdata = star_grid, model = model)
print(ok)
rev_trans = function(pred, var, obs){
    bt = exp(pred + (var / 2))
    mu_bt = mean(bt, na.rm = TRUE)
    mu_original = mean(obs, na.rm = TRUE)
    k0 = mu_original / mu_bt
    btt = bt * k0
    return(btt)
}
