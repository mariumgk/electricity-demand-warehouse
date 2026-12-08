CREATE OR REPLACE VIEW analytics.vw_hourly AS
SELECT f.*,a.authority_name,a.region,a.timezone_name,d.full_date,d.year,d.quarter,d.month,d.weekday,d.season,
 t.hour_number,t.local_hour,t.daypart,t.utc_offset_minutes,t.dst_flag,q.excluded_reason,q.original_missing,q.forecast_missing,q.zero_review,
 b.filename,b.checksum,b.source_url,s.scope_status
FROM warehouse.fact_demand_forecast_hourly f
JOIN warehouse.dim_authority a USING(authority_key)
JOIN warehouse.dim_date d USING(date_key)
JOIN warehouse.dim_time t USING(time_key)
JOIN warehouse.dim_quality q USING(quality_key)
JOIN warehouse.dim_source_batch b USING(batch_key)
LEFT JOIN staging.scope_review s ON s.authority_code=f.authority_code AND s.reporting_year=d.year;

CREATE OR REPLACE VIEW analytics.vw_expected_hour AS
SELECT a.authority_key,a.authority_code,g.utc_hour,
 ((g.utc_hour-interval '1 hour') AT TIME ZONE a.timezone_name)::date AS full_date,
 extract(hour FROM g.utc_hour AT TIME ZONE a.timezone_name)::integer AS local_hour
FROM warehouse.dim_authority a
CROSS JOIN LATERAL generate_series(
 ('2022-01-01'::timestamp AT TIME ZONE a.timezone_name)+interval '1 hour',
 '2026-01-01'::timestamp AT TIME ZONE a.timezone_name,interval '1 hour') g(utc_hour)
WHERE a.authority_key<>0 AND g.utc_hour>=a.effective_from AND (a.effective_to IS NULL OR g.utc_hour<a.effective_to);

CREATE OR REPLACE VIEW analytics.vw_daily_coverage AS
SELECT e.authority_key,e.authority_code,d.date_key,d.full_date,d.year,d.season,
 count(*) AS expected_hours,count(f.fact_key) AS recorded_hours,count(*) FILTER(WHERE f.valid_pair_flag) AS valid_pairs,
 count(*)-count(*) FILTER(WHERE f.valid_pair_flag) AS missing_or_invalid_pairs
FROM analytics.vw_expected_hour e JOIN warehouse.dim_date d ON d.full_date=e.full_date
LEFT JOIN warehouse.fact_demand_forecast_hourly f ON f.authority_code=e.authority_code AND f.utc_hour=e.utc_hour
GROUP BY e.authority_key,e.authority_code,d.date_key,d.full_date,d.year,d.season;

CREATE OR REPLACE VIEW analytics.vw_scope_segment_year AS
WITH expected AS (
 SELECT e.authority_code,d.year,d.season,e.local_hour,count(*) AS expected_hours
 FROM analytics.vw_expected_hour e JOIN warehouse.dim_date d USING(full_date) GROUP BY 1,2,3,4
), observed AS (
 SELECT authority_code,year,season,local_hour,count(*) FILTER(WHERE valid_pair_flag) AS eligible_hours,
 count(*) FILTER(WHERE valid_pair_flag AND actual_mw>0) AS positive_pairs,
 count(*) FILTER(WHERE valid_pair_flag AND actual_mw>0 AND signed_error_mw>0.05*actual_mw) AS large_misses,
 sum(abs_error_mw) FILTER(WHERE valid_pair_flag AND actual_mw>0) AS sum_abs,
 sum(actual_mw) FILTER(WHERE valid_pair_flag AND actual_mw>0) AS sum_actual
 FROM analytics.vw_hourly GROUP BY 1,2,3,4
)
SELECT e.*,coalesce(o.eligible_hours,0) AS eligible_hours,coalesce(o.positive_pairs,0) AS positive_pairs,
 coalesce(o.large_misses,0) AS large_misses,o.sum_abs,o.sum_actual,s.scope_status,
 100.0*coalesce(o.eligible_hours,0)/nullif(e.expected_hours,0) AS coverage_pct
FROM expected e LEFT JOIN observed o USING(authority_code,year,season,local_hour)
LEFT JOIN staging.scope_review s ON s.authority_code=e.authority_code AND s.reporting_year=e.year;

CREATE OR REPLACE VIEW analytics.vw_review_priorities AS
WITH eligible AS (SELECT * FROM analytics.vw_scope_segment_year WHERE scope_status='VERIFIED' AND coverage_pct>=90 AND eligible_hours>=60),
pooled AS (SELECT authority_code,season,local_hour,count(*) AS eligible_years,
 count(*) FILTER(WHERE large_misses>=2) AS recurring_years,sum(eligible_hours) AS eligible_hours,
 100.0*sum(large_misses)/nullif(sum(positive_pairs),0) AS large_underforecast_pct,
 100.0*sum(sum_abs)/nullif(sum(sum_actual),0) AS wape_pct
 FROM eligible GROUP BY 1,2,3 HAVING count(*) FILTER(WHERE large_misses>=2)>=2)
SELECT dense_rank() OVER(ORDER BY large_underforecast_pct DESC NULLS LAST,wape_pct DESC NULLS LAST) AS review_rank,* FROM pooled;
