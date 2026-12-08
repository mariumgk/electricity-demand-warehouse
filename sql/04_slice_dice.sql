-- Which 2025 summer evening hours show underforecasting?
SELECT authority_code,local_hour,scope_status,
 count(*) FILTER(WHERE valid_pair_flag) AS eligible_hours,
 avg(abs_error_mw) FILTER(WHERE valid_pair_flag) AS mae_mw,
 sqrt(avg(squared_error) FILTER(WHERE valid_pair_flag)) AS rmse_mw,
 avg(signed_error_mw) FILTER(WHERE valid_pair_flag) AS bias_mw,
 100.0*sum(abs_error_mw) FILTER(WHERE valid_pair_flag AND actual_mw>0)/nullif(sum(actual_mw) FILTER(WHERE valid_pair_flag AND actual_mw>0),0) AS wape_pct,
 100.0*count(*) FILTER(WHERE valid_pair_flag AND actual_mw>0 AND signed_error_mw>0.05*actual_mw)/nullif(count(*) FILTER(WHERE valid_pair_flag AND actual_mw>0),0) AS large_underforecast_pct,
 100.0*sum(abs_error_mw) FILTER(WHERE valid_pair_flag AND peak_flag AND actual_mw>0)/nullif(sum(actual_mw) FILTER(WHERE valid_pair_flag AND peak_flag AND actual_mw>0),0) AS peak_wape_pct
 FROM analytics.vw_hourly WHERE year=2025 AND season='JJA' AND daypart='Evening' GROUP BY 1,2,3 ORDER BY 1,2;
