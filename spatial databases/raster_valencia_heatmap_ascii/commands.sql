--1
--docker exec -i sd_docker-postgres-1 sh -c "raster2pgsql -s 25830 -I -C -M -t 50x50 /tmp/grid.asc public.lst_valencia2 | psql -U postgres -d valencia_heatmap"
SELECT DropRasterConstraints('lst_valencia2', 'rast');
UPDATE lst_valencia2 SET rast = ST_SetBandNoDataValue(rast, 1, -9999); -- set no data value to -9999
SELECT AddRasterConstraints('lst_valencia2', 'rast');
SELECT COUNT(*) FROM lst_valencia2; --25
SELECT SUM(ST_Count(rast, 1, true)) AS valid_pixels FROM lst_valencia2; --42856
SELECT (ST_SummaryStatsAgg(rast, 1, true)).* FROM lst_valencia2; -- min: 26.83, max: 41.91

--2
SELECT (ST_SummaryStatsAgg(ST_Clip(rast, g), 1, true)).mean
FROM lst_valencia2, ST_Buffer(ST_SetSRID(ST_MakePoint(725500, 4372300), 25830), 400) AS g
WHERE ST_Intersects(rast, g); -- 38.00


--3
SELECT COUNT(v) * MAX(px) / 10000                       AS total_ha,
       COUNT(*) FILTER (WHERE v >= 38) * MAX(px) / 10000 AS area_ha,
       100.0 * COUNT(*) FILTER (WHERE v >= 38) / COUNT(v) AS percentage
FROM (
  SELECT ABS(ST_ScaleX(rast) * ST_ScaleY(rast)) AS px,
         (ST_DumpValues(rast)).valarray
  FROM lst_valencia2
) t,
generate_subscripts(valarray, 1) AS r,
generate_subscripts(valarray, 2) AS c,
LATERAL (SELECT valarray[r][c] AS v) x;
-- total area: 10714ha,	affected area: 379ha, percentage: 3.54%

--4
WITH px AS (
  SELECT unnest((ST_DumpValues(rast)).valarray) AS v,
         ABS(ST_ScaleX(rast) * ST_ScaleY(rast)) AS pixel_area
  FROM lst_valencia2
),
p AS (
  SELECT percentile_cont(0.9) WITHIN GROUP (ORDER BY v) AS p90
  FROM px
  WHERE v IS NOT NULL
)
SELECT p.p90,
       COUNT(*)                         AS pixels,
       SUM(px.pixel_area) / 10000       AS area_ha
FROM px, p
WHERE px.v >= p.p90
GROUP BY p.p90; --p90: 35.74, pixels: 4293 area: 1073.25ha
