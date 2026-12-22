-- First look: advertised minus control, with a 95% confidence interval and z-score.
-- Query 04 shows the groups were not identical, so query 05 corrects this number.
WITH long AS (
  SELECT treatment, 'visit' AS metric, visit AS y FROM raw_users
  UNION ALL SELECT treatment, 'conversion', conversion FROM raw_users),
g AS (
  SELECT metric,
         AVG(y) FILTER (treatment = 1) AS pt, AVG(y) FILTER (treatment = 0) AS pc,
         COUNT(*) FILTER (treatment = 1) AS nt, COUNT(*) FILTER (treatment = 0) AS nc
  FROM long GROUP BY metric),
s AS (SELECT *, pt - pc AS lift, SQRT(pt*(1-pt)/nt + pc*(1-pc)/nc) AS se FROM g)
SELECT metric, ROUND(100*pc, 4) AS control_pct, ROUND(100*pt, 4) AS advertised_pct,
       ROUND(100*lift, 4) AS lift_points,
       ROUND(100*(lift - 1.96*se), 4) AS ci_low, ROUND(100*(lift + 1.96*se), 4) AS ci_high,
       ROUND(lift/se, 1) AS z_score,
       ROUND(100*lift/pc, 1) AS relative_lift_pct
FROM s ORDER BY metric DESC;
