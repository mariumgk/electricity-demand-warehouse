CREATE TEMP TABLE work_fact (
 authority_code text, full_date date, batch_key integer, utc_hour timestamptz,
 actual_mw numeric, forecast_mw numeric, valid_pair_flag boolean, ramp_mw numeric,
 peak_flag boolean, high_ramp_flag boolean, demand_segment varchar(12),
 hour_number smallint, local_hour smallint, daypart text, utc_offset_minutes smallint,dst_flag boolean,
 original_missing boolean, forecast_missing boolean, duplicate boolean, imputed_available boolean, zero_review boolean,excluded_reason text
) ON COMMIT DROP;
CREATE TEMP TABLE work_dates (full_date date,year smallint,quarter smallint,month smallint,weekday text,season varchar(3)) ON COMMIT DROP;

-- COPY work_fact and work_dates via notebook, seed authority metadata, then execute:

INSERT INTO warehouse.dim_date(full_date,year,quarter,month,weekday,season)
 SELECT full_date,year,quarter,month,weekday,season FROM work_dates ON CONFLICT(full_date) DO NOTHING;
INSERT INTO warehouse.dim_time(hour_number,local_hour,daypart,utc_offset_minutes,dst_flag)
 SELECT DISTINCT hour_number,local_hour,daypart,utc_offset_minutes,dst_flag FROM work_fact ON CONFLICT DO NOTHING;
INSERT INTO warehouse.dim_quality(original_missing,forecast_missing,duplicate,imputed_available,zero_review,excluded_reason)
 SELECT DISTINCT original_missing,forecast_missing,duplicate,imputed_available,zero_review,excluded_reason FROM work_fact ON CONFLICT DO NOTHING;
CREATE TEMP TABLE resolved ON COMMIT DROP AS
SELECT a.authority_key,w.authority_code,d.date_key,t.time_key,q.quality_key,w.batch_key,w.utc_hour,
 w.actual_mw,w.forecast_mw,
 CASE WHEN w.valid_pair_flag THEN w.actual_mw-w.forecast_mw END AS signed_error_mw,
 CASE WHEN w.valid_pair_flag THEN abs(w.actual_mw-w.forecast_mw) END AS abs_error_mw,
 CASE WHEN w.valid_pair_flag THEN (w.actual_mw-w.forecast_mw)*(w.actual_mw-w.forecast_mw) END AS squared_error,
 w.valid_pair_flag,CASE WHEN w.valid_pair_flag THEN w.actual_mw>w.forecast_mw END AS underforecast_flag,
 w.ramp_mw,w.peak_flag,w.high_ramp_flag,w.demand_segment
FROM work_fact w
JOIN warehouse.dim_authority a ON a.authority_code=w.authority_code AND w.utc_hour>=a.effective_from AND (a.effective_to IS NULL OR w.utc_hour<a.effective_to)
JOIN warehouse.dim_date d ON d.full_date=w.full_date
JOIN warehouse.dim_time t ON (t.hour_number,t.local_hour,t.daypart,t.utc_offset_minutes,t.dst_flag) IS NOT DISTINCT FROM (w.hour_number,w.local_hour,w.daypart,w.utc_offset_minutes,w.dst_flag)
JOIN warehouse.dim_quality q ON (q.original_missing,q.forecast_missing,q.duplicate,q.imputed_available,q.zero_review,q.excluded_reason) IS NOT DISTINCT FROM (w.original_missing,w.forecast_missing,w.duplicate,w.imputed_available,w.zero_review,w.excluded_reason);

INSERT INTO warehouse.fact_demand_forecast_hourly (authority_key, authority_code, date_key, time_key, quality_key, batch_key, utc_hour, actual_mw, forecast_mw, signed_error_mw, abs_error_mw, squared_error, valid_pair_flag, underforecast_flag, ramp_mw, peak_flag, high_ramp_flag, demand_segment) SELECT authority_key, authority_code, date_key, time_key, quality_key, batch_key, utc_hour, actual_mw, forecast_mw, signed_error_mw, abs_error_mw, squared_error, valid_pair_flag, underforecast_flag, ramp_mw, peak_flag, high_ramp_flag, demand_segment FROM resolved
ON CONFLICT(authority_code,utc_hour) DO UPDATE SET authority_key=EXCLUDED.authority_key, date_key=EXCLUDED.date_key, time_key=EXCLUDED.time_key, quality_key=EXCLUDED.quality_key, batch_key=EXCLUDED.batch_key, actual_mw=EXCLUDED.actual_mw, forecast_mw=EXCLUDED.forecast_mw, signed_error_mw=EXCLUDED.signed_error_mw, abs_error_mw=EXCLUDED.abs_error_mw, squared_error=EXCLUDED.squared_error, valid_pair_flag=EXCLUDED.valid_pair_flag, underforecast_flag=EXCLUDED.underforecast_flag, ramp_mw=EXCLUDED.ramp_mw, peak_flag=EXCLUDED.peak_flag, high_ramp_flag=EXCLUDED.high_ramp_flag, demand_segment=EXCLUDED.demand_segment;
DELETE FROM warehouse.fact_demand_forecast_hourly f WHERE NOT EXISTS (SELECT 1 FROM resolved r WHERE r.authority_code=f.authority_code AND r.utc_hour=f.utc_hour);
