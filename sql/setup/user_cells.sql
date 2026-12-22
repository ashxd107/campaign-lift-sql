-- Put every user into a cell of similar users, using five pre-campaign features cut at their quintiles.
-- Cut points come from the training half only. Half the users (by hash) are kept aside as a holdout.
CREATE OR REPLACE TABLE user_cells AS
WITH cuts AS (
  SELECT list_distinct(quantile_cont(f0, [.2,.4,.6,.8])) AS c0, list_distinct(quantile_cont(f2, [.2,.4,.6,.8])) AS c2,
         list_distinct(quantile_cont(f6, [.2,.4,.6,.8])) AS c6, list_distinct(quantile_cont(f8, [.2,.4,.6,.8])) AS c8,
         list_distinct(quantile_cont(f9, [.2,.4,.6,.8])) AS c9
  FROM raw_users WHERE hash(user_row) % 2 = 0)
SELECT CASE WHEN hash(user_row) % 2 = 0 THEN 'train' ELSE 'holdout' END AS split,
       concat_ws('-', len(list_filter(c0, lambda x: f0 > x)), len(list_filter(c2, lambda x: f2 > x)), len(list_filter(c6, lambda x: f6 > x)),
                      len(list_filter(c8, lambda x: f8 > x)), len(list_filter(c9, lambda x: f9 > x))) AS cell,
       treatment, visit, conversion
FROM raw_users, cuts;
