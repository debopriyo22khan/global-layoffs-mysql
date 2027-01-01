-- fields ym,reports,with_count,reported_jobs,cumulative_jobs,peak_rank
WITH monthly AS (
 SELECT DATE_FORMAT(event_day,'%Y-%m') AS ym,COUNT(*) AS reports,COUNT(jobs) AS with_count,SUM(jobs) AS reported_jobs
 FROM events WHERE event_day IS NOT NULL GROUP BY ym
)
SELECT monthly.*,SUM(reported_jobs) OVER(ORDER BY ym ROWS UNBOUNDED PRECEDING) AS cumulative_jobs,
 DENSE_RANK() OVER(ORDER BY reported_jobs DESC) AS peak_rank
FROM monthly ORDER BY ym;
