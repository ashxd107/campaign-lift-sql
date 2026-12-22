-- The groups differ slightly before the campaign, so compare like with like:
-- measure lift inside each cell of similar users, then average the cells by their size.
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
r AS (SELECT metric, AVG(y) FILTER (treatment = 1) - AVG(y) FILTER (treatment = 0) AS raw_lift FROM long GROUP BY metric)
SELECT metric, cells AS cells_used, ROUND(100*covered, 2) AS pct_users_covered,
       ROUND(100*raw_lift, 4) AS raw_lift_points, ROUND(100*lift, 4) AS adjusted_lift_points,
       ROUND(100*(lift - 1.96*se), 4) AS ci_low, ROUND(100*(lift + 1.96*se), 4) AS ci_high,
       ROUND(100*lift/base, 1) AS adjusted_relative_lift_pct
FROM a JOIN r USING (metric) ORDER BY metric DESC;
