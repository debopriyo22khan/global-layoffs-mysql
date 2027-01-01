-- fields yr,company,reported_jobs,year_rank
WITH yearly AS (
 SELECT YEAR(event_day) AS yr,company,SUM(jobs) AS reported_jobs FROM events
 WHERE event_day IS NOT NULL AND jobs IS NOT NULL GROUP BY yr,company
), leaders AS (
 SELECT yearly.*,DENSE_RANK() OVER (PARTITION BY yr ORDER BY reported_jobs DESC) AS year_rank FROM yearly
)
SELECT * FROM leaders WHERE year_rank<=5 ORDER BY yr,year_rank,company;
