-- Who should see the ads? Rank cells by lift in the training half, split users into 10 groups,
-- then measure each group's lift on the holdout half, which the ranking never saw.
-- Lift is compared inside cells first, like query 05, so group differences do not leak in.
WITH train AS (
  SELECT cell, COUNT(*) AS n, COUNT(*) FILTER (treatment = 0) AS nc, COUNT(*) FILTER (treatment = 1) AS nt,
         AVG(visit) FILTER (treatment = 1) - AVG(visit) FILTER (treatment = 0) AS lift
  FROM user_cells WHERE split = 'train' GROUP BY cell),
scored AS (  -- small cells are noisy, so they get the overall average lift
  SELECT cell, n, CASE WHEN nc >= 500 AND nt >= 500 THEN lift
                       ELSE (SELECT AVG(visit) FILTER (treatment = 1) - AVG(visit) FILTER (treatment = 0) FROM user_cells WHERE split = 'train') END AS score
  FROM train),
grouped AS (
  SELECT cell, LEAST(10, 1 + FLOOR(10.0 * (SUM(n) OVER (ORDER BY score DESC, cell) - n / 2.0) / SUM(n) OVER ()))::INT AS response_group
  FROM scored),
hc AS (
  SELECT cell, COUNT(*) AS n, AVG(visit) FILTER (treatment = 0) AS pc, AVG(visit) FILTER (treatment = 1) AS pt,
         COUNT(*) FILTER (treatment = 0) AS nc, COUNT(*) FILTER (treatment = 1) AS nt
  FROM user_cells WHERE split = 'holdout' GROUP BY cell),
h AS (
  SELECT response_group, SUM(n)::BIGINT AS users, SUM(n*pc)/SUM(n) AS pc, SUM(n*pt)/SUM(n) AS pt,
         SQRT(SUM(n*n*(pt*(1-pt)/nt + pc*(1-pc)/nc)))/SUM(n) AS se
  FROM hc JOIN grouped USING (cell) WHERE nt >= 30 AND nc >= 30 GROUP BY response_group)
SELECT response_group, users, ROUND(100.0 * SUM(users) OVER w / SUM(users) OVER (), 1) AS cum_pct_users,
       ROUND(100*pc, 3) AS control_pct, ROUND(100*pt, 3) AS advertised_pct, ROUND(100*(pt - pc), 3) AS lift_points,
       ROUND(196 * se, 3) AS ci_plus_minus,
       ROUND(100.0 * SUM(users*(pt-pc)) OVER w / SUM(users*(pt-pc)) OVER (), 1) AS cum_pct_extra_visits
FROM h WINDOW w AS (ORDER BY response_group) ORDER BY response_group;
