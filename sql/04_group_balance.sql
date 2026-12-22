-- Were the two groups alike before the ads? Standardised mean difference per feature; under 0.1 is the usual limit.
WITH long AS (UNPIVOT (SELECT treatment, f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,f10,f11 FROM raw_users)
              ON f0,f1,f2,f3,f4,f5,f6,f7,f8,f9,f10,f11 INTO NAME feature VALUE v)
SELECT feature, ROUND(AVG(v) FILTER (treatment=1), 4) AS advertised_mean, ROUND(AVG(v) FILTER (treatment=0), 4) AS control_mean,
       ROUND(ABS(AVG(v) FILTER (treatment=1) - AVG(v) FILTER (treatment=0))
             / SQRT((VAR_SAMP(v) FILTER (treatment=1) + VAR_SAMP(v) FILTER (treatment=0)) / 2), 4) AS std_difference
FROM long GROUP BY feature ORDER BY std_difference DESC;
