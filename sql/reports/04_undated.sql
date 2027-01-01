-- fields source_id,company,city,country,jobs
SELECT source_id,company,city,country,jobs FROM events WHERE event_day IS NULL ORDER BY source_id;
