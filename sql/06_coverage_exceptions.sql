-- Which authority-years have weak eligible-hour coverage?
SELECT authority_code,year,sum(expected_hours) expected_hours,sum(recorded_hours) recorded_hours,sum(valid_pairs) valid_pairs,100.0*sum(valid_pairs)/nullif(sum(expected_hours),0) coverage_pct FROM analytics.vw_daily_coverage GROUP BY 1,2 ORDER BY coverage_pct,authority_code,year;
