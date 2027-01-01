-- fields yr,reports,with_count,reported_jobs
SELECT YEAR(event_day) AS yr,COUNT(*) AS reports,COUNT(jobs) AS with_count,SUM(jobs) AS reported_jobs
FROM events WHERE event_day IS NOT NULL GROUP BY yr ORDER BY yr;
