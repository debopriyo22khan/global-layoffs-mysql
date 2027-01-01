CREATE DATABASE IF NOT EXISTS dk_layoffs CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_as_cs;
USE dk_layoffs;
SET NAMES utf8mb4;
SET SESSION sql_mode='STRICT_TRANS_TABLES,ONLY_FULL_GROUP_BY,NO_BACKSLASH_ESCAPES';
DROP TABLE IF EXISTS events, excluded, candidates, typed_events, source_events;
CREATE TABLE source_events (
 source_id INT PRIMARY KEY,company VARCHAR(190),city VARCHAR(160),industry VARCHAR(100),
 jobs_text VARCHAR(50),pct_text VARCHAR(50),when_text VARCHAR(30),
 stage_name VARCHAR(80),country VARCHAR(80),funding_text VARCHAR(50)
);
