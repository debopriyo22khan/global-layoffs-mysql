-- fields source_rows,excluded_rows,retained,with_count,reported_jobs,dated_jobs,undated_jobs,inferred_labels
SELECT (SELECT COUNT(*) FROM source_events) AS source_rows,(SELECT COUNT(*) FROM excluded) AS excluded_rows,
 COUNT(*) AS retained,COUNT(jobs) AS with_count,SUM(jobs) AS reported_jobs,
 SUM(IF(event_day IS NOT NULL,jobs,0)) AS dated_jobs,
 SUM(IF(event_day IS NULL,jobs,0)) AS undated_jobs,SUM(inferred) AS inferred_labels
FROM events;
