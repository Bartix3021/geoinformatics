--1
SELECT COUNT(*) FROM lst_valencia; --16
SELECT ST_SRID(rast), ST_PixelWidth(rast), ST_PixelHeight(rast) FROM lst_valencia; -- 25830, 30, 30
SELECT (ST_SummaryStatsAgg(rast, 1, true)).* FROM lst_valencia; -- min: -999, max: 43.9471054077148 min not plausible, max plausible
SELECT DropRasterConstraints('lst_valencia', 'rast');
UPDATE lst_valencia SET rast = ST_SetBandNoDataValue(rast, 1, -999); -- set no data value to -999
SELECT AddRasterConstraints('lst_valencia', 'rast');
SELECT (ST_SummaryStatsAgg(rast, 1, true)).* FROM lst_valencia; -- min: 20.0308570861816, max: 43.9471054077148


--2
WITH g AS (
  SELECT ST_MakeEnvelope(724800, 4373250, 725800, 4374250, 25830) AS geom
)
SELECT (ST_SummaryStatsAgg(ST_Clip(d.rast, g.geom), 1, true)).mean
FROM lst_valencia d, g
WHERE ST_Intersects(d.rast, g.geom); -- mean: 40.7

SELECT SUM(ST_Count(ST_Clip(rast, env))) AS pixel_count
FROM lst_valencia,
     ST_MakeEnvelope(724800, 4373250, 725800, 4374250, 25830) AS env
WHERE ST_Intersects(rast, env); --1156


--3
SELECT COUNT(*) FILTER (WHERE valarray[r][c] > 38) AS matching,
       COUNT(*) FILTER (WHERE valarray[r][c] > 38)
         * MAX(ST_PixelWidth(rast) * ST_PixelHeight(rast)) / 10000 AS area_ha
FROM (
  SELECT rid, rast, (ST_DumpValues(rast)).valarray
  FROM lst_valencia
) t,
generate_subscripts(valarray, 1) AS r,
generate_subscripts(valarray, 2) AS c; -- 2126, 191.34 ha

--check
SELECT SUM(ST_Area((p).geom)) / 10000 AS area_ha
FROM (SELECT ST_PixelAsPolygons(rast, 1) AS p FROM lst_valencia) t
WHERE (p).val > 38;

--4
SELECT percentile_cont(0.9) WITHIN GROUP (ORDER BY v) AS p90,
FROM (
  SELECT unnest((ST_DumpValues(rast)).valarray) AS v
  FROM lst_valencia
) t
WHERE v IS NOT NULL; -- median: 31.0814685821533, p90: 36.6476615905762, difference: 5.56619300842285


