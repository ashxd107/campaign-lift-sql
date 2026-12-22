-- The trap: comparing people who saw the ad with everyone who did not.
-- Who sees an ad is not random, so that comparison mixes the ad's effect with who was picked.
-- Fair version: the adjusted lift from query 05 divided by the share of the advertised group that saw the ad.
WITH long AS (
  SELECT cell, treatment, 'visit' AS metric, visit AS y FROM user_cells
  UNION ALL SELECT cell, treatment, 'conversion', conversion FROM user_cells),
c AS (
  SELECT metric, cell, COUNT(*) AS n,
         COUNT(*) FILTER (treatment = 1) AS nt, COUNT(*) FILTER (treatment = 0) AS nc,
         AVG(y) FILTER (treatment = 1) AS pt, AVG(y) FILTER (treatment = 0) AS pc
  FROM long GROUP BY metric, cell),
k AS (SELECT *, n / SUM(n) OVER (PARTITION BY metric) AS w FROM c WHERE nt >= 30 AND nc >= 30),
a AS (
  SELECT metric, COUNT(*) AS cells, SUM(w * (pt - pc)) / SUM(w) AS lift, SUM(w * pc) / SUM(w) AS base,
         SQRT(SUM(w*w * (pt*(1-pt)/nt + pc*(1-pc)/nc))) / SUM(w) AS se, SUM(w) AS covered
  FROM k GROUP BY metric),
e AS (
  SELECT 'visit' AS metric, AVG(visit) FILTER (exposure = 1) AS saw, AVG(visit) FILTER (exposure = 0) AS not_saw,
         AVG(exposure) FILTER (treatment = 1) AS seen_share FROM raw_users
  UNION ALL
  SELECT 'conversion', AVG(conversion) FILTER (exposure = 1), AVG(conversion) FILTER (exposure = 0),
         AVG(exposure) FILTER (treatment = 1) FROM raw_users)
SELECT metric, ROUND(100*saw, 3) AS saw_ad_pct, ROUND(100*not_saw, 3) AS did_not_see_pct,
       ROUND(100*(saw - not_saw), 3) AS naive_effect_points, ROUND(100*lift/seen_share, 3) AS fair_effect_points,
       ROUND((saw - not_saw) / (lift/seen_share), 2) AS naive_divided_by_fair
FROM a JOIN e USING (metric) ORDER BY metric DESC;
