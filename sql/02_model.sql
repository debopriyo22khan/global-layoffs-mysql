-- Keep the source row for audit. Map textual NULL and blank fields to SQL null.
CREATE TABLE typed_events AS
WITH prep AS (
 SELECT source_id,TRIM(company) AS company, TRIM(city) AS city,
 NULLIF(NULLIF(TRIM(industry),'NULL'),'') AS sector,
 NULLIF(NULLIF(TRIM(jobs_text),'NULL'),'') AS jobs,
 NULLIF(NULLIF(TRIM(pct_text),'NULL'),'') AS pct,
 NULLIF(NULLIF(TRIM(when_text),'NULL'),'') AS stamp,
 NULLIF(NULLIF(TRIM(stage_name),'NULL'),'') AS stage_name,
 TRIM(TRAILING '.' FROM TRIM(country)) AS country,
 NULLIF(NULLIF(TRIM(funding_text),'NULL'),'') AS funds FROM source_events
)
SELECT source_id,company,
 CASE city WHEN 'Dusseldorf' THEN 'Düsseldorf' WHEN 'Malmo' THEN 'Malmö'
 WHEN 'Shenzen' THEN 'Shenzhen' ELSE city END AS city,
 CASE WHEN sector IN ('CryptoCurrency','Crypto Currency') THEN 'Crypto' ELSE sector END AS industry,
 CAST(jobs AS UNSIGNED) AS jobs,
 CAST(pct AS DECIMAL(9,6)) AS workforce_share,
 CASE WHEN stamp LIKE '%/%' THEN STR_TO_DATE(stamp,'%m/%d/%Y')
 WHEN stamp LIKE '%-%' THEN STR_TO_DATE(stamp,'%Y-%m-%d') END AS event_day,
 stage_name,country,CAST(funds AS DECIMAL(16,3)) AS funds_m
FROM prep;

-- Count each record once and retain a pointer to the first copy.
CREATE TABLE candidates AS
SELECT t.*, ROW_NUMBER() OVER matches AS copy_no, FIRST_VALUE(source_id) OVER matches AS first_id
FROM typed_events AS t
WINDOW matches AS (PARTITION BY company,city,industry,jobs,workforce_share,event_day,stage_name,country,funds_m ORDER BY source_id);

-- Exclusion reasons are mutually exclusive. A duplicate with no measure is counted once.
CREATE TABLE excluded (source_id INT PRIMARY KEY,reason VARCHAR(32),duplicate_of INT);
INSERT INTO excluded
SELECT source_id,
 CASE WHEN copy_no>1 THEN 'Duplicate' WHEN workforce_share NOT BETWEEN 0 AND 1 THEN 'Invalid fraction'
 ELSE 'Neither measure' END, IF(copy_no>1,first_id,NULL)
FROM candidates WHERE copy_no>1 OR workforce_share NOT BETWEEN 0 AND 1
 OR (jobs IS NULL AND workforce_share IS NULL);

-- Fill a missing sector only for an unambiguous company/country match.
CREATE TABLE events AS
WITH labels AS (
 SELECT company,country,MIN(industry) AS known_industry
 FROM candidates WHERE copy_no=1 GROUP BY company,country HAVING COUNT(DISTINCT industry)=1
)
SELECT c.source_id,c.company,c.city,c.country,COALESCE(c.industry,l.known_industry,'Unclassified') AS industry,
 (c.industry IS NULL AND l.known_industry IS NOT NULL) AS inferred,
 c.event_day,c.jobs,c.workforce_share,c.stage_name,c.funds_m
FROM candidates c LEFT JOIN labels l USING(company,country)
WHERE NOT EXISTS(SELECT 1 FROM excluded x WHERE c.source_id=x.source_id);
ALTER TABLE events ADD PRIMARY KEY(source_id), ADD INDEX ix_date(event_day), ADD INDEX ix_company(company);
