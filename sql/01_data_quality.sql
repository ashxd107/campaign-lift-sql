-- Gate: the pipeline stops if any check fails. Each row is one check; bad_rows must be 0.
SELECT 'missing values' AS check_name,
       COUNT(*) FILTER (f0+f1+f2+f3+f4+f5+f6+f7+f8+f9+f10+f11+treatment+visit+conversion+exposure IS NULL) AS bad_rows
FROM raw_users
UNION ALL
SELECT 'flags must be 0 or 1', COUNT(*) FILTER (treatment NOT IN (0,1) OR visit NOT IN (0,1) OR conversion NOT IN (0,1) OR exposure NOT IN (0,1)) FROM raw_users
UNION ALL
SELECT 'conversion without a visit', COUNT(*) FILTER (conversion = 1 AND visit = 0) FROM raw_users
UNION ALL
SELECT 'control user saw the ad', COUNT(*) FILTER (treatment = 0 AND exposure = 1) FROM raw_users;
