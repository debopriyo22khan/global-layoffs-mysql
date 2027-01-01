-- fields balance_delta,empty_events,bad_ratios,duplicate_delta,no_measure_delta,parse_errors,undated_jobs_delta
SELECT (SELECT COUNT(*) FROM source_events)-(SELECT COUNT(*) FROM excluded)-COUNT(*) AS balance_delta,
 SUM(jobs IS NULL AND workforce_share IS NULL) AS empty_events,
 SUM(IF(workforce_share NOT BETWEEN 0 AND 1,1,0)) AS bad_ratios,
 (SELECT COUNT(*) FROM excluded WHERE reason='Duplicate')-5 AS duplicate_delta,
 (SELECT COUNT(*) FROM excluded WHERE reason='Neither measure')-361 AS no_measure_delta,
 (SELECT COUNT(*) FROM source_events s JOIN typed_events t USING(source_id)
 WHERE s.when_text NOT IN ('NULL','') AND t.event_day IS NULL) AS parse_errors,
 SUM(CASE WHEN event_day IS NULL THEN jobs ELSE 0 END)-500 AS undated_jobs_delta
FROM events;
