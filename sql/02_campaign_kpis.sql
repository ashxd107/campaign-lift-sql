-- KPIs for the advertised group and the held-back control group.
SELECT CASE treatment WHEN 1 THEN 'Advertised' ELSE 'Control' END AS user_group,
       COUNT(*) AS users,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_users,
       SUM(visit) AS visits, SUM(conversion) AS conversions,
       ROUND(100.0 * AVG(visit), 3) AS visit_rate_pct,
       ROUND(100.0 * AVG(conversion), 4) AS conversion_rate_pct,
       ROUND(100.0 * AVG(exposure), 2) AS saw_ad_pct
FROM raw_users GROUP BY treatment ORDER BY treatment DESC;
