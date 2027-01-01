-- fields industry,reports,with_count,reported_jobs,coverage_pct
SELECT industry,COUNT(*) AS reports,COUNT(jobs) AS with_count,SUM(jobs) AS reported_jobs,
 ROUND(100*COUNT(jobs)/COUNT(*),1) AS coverage_pct
FROM events GROUP BY industry ORDER BY reported_jobs DESC,industry;
