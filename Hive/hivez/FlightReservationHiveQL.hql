-- ============================================================
--  HiveQL: Flight Reservation / Flight Information System
--  Datasets: 2007.csv and 2008.csv
--  Tasks: (a) Create/Drop/Alter  (b) Load data / Insert
--         (c) Display data       (d) Create Index
--         (e) Join
-- ============================================================

-- ─────────────────────────────────────────────────────────────
-- SETUP: Enable current-DB display in CLI
-- ─────────────────────────────────────────────────────────────
SET hive.cli.print.current.db=true;

-- Enable dynamic partitioning (needed for task b)
SET hive.exec.dynamic.partition=true;
SET hive.exec.dynamic.partition.mode=nonstrict;

-- Required to skip the CSV header row on load
SET hive.mapred.supports.subdirectories=true;


-- ============================================================
-- (a) CREATING, DROPPING, AND ALTERING TABLES
-- ============================================================

-- 1. Create the database
CREATE DATABASE IF NOT EXISTS FlightDB;

USE FlightDB;

-- 2. Create main FlightInfo table for 2007
CREATE TABLE IF NOT EXISTS FlightInfo2007
(
    Year               SMALLINT,
    Month              TINYINT,
    DayofMonth         TINYINT,
    DayOfWeek          TINYINT,
    DepTime            INT,
    CRSDepTime         INT,
    ArrTime            INT,
    CRSArrTime         INT,
    UniqueCarrier      STRING,
    FlightNum          STRING,
    TailNum            STRING,
    ActualElapsedTime  INT,
    CRSElapsedTime     INT,
    AirTime            INT,
    ArrDelay           INT,
    DepDelay           INT,
    Origin             STRING,
    Dest               STRING,
    Distance           INT,
    TaxiIn             INT,
    TaxiOut            INT,
    Cancelled          TINYINT,
    CancellationCode   STRING,
    Diverted           TINYINT,
    CarrierDelay       INT,
    WeatherDelay       INT,
    NASDelay           INT,
    SecurityDelay      INT,
    LateAircraftDelay  INT
)
COMMENT 'Flight Information Table 2007'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
STORED AS TEXTFILE
TBLPROPERTIES (
    'creator'     = 'Student',
    'created_at'  = 'Flight Reservation Assignment',
    'skip.header.line.count' = '1'   -- skips the CSV header row
);

-- 3. Create FlightInfo2008 with the same schema as 2007
CREATE TABLE IF NOT EXISTS FlightInfo2008 LIKE FlightInfo2007;

-- ── Alter: add DBPROPERTIES to the database ──
ALTER DATABASE FlightDB SET DBPROPERTIES (
    'creator'      = 'Student',
    'created_for'  = 'Flight Reservation HiveQL Assignment'
);

-- Verify the database properties
DESCRIBE DATABASE EXTENDED FlightDB;

-- ── Alter: add a column to FlightInfo2007 ──
-- (Example: add a computed label column)
ALTER TABLE FlightInfo2007 ADD COLUMNS (DelayCategory STRING);

-- ── Drop the extra column by recreating without it ──
-- Hive does not support DROP COLUMN directly.
-- Use REPLACE COLUMNS to redefine the schema (removes DelayCategory):
ALTER TABLE FlightInfo2007 REPLACE COLUMNS
(
    Year               SMALLINT,
    Month              TINYINT,
    DayofMonth         TINYINT,
    DayOfWeek          TINYINT,
    DepTime            INT,
    CRSDepTime         INT,
    ArrTime            INT,
    CRSArrTime         INT,
    UniqueCarrier      STRING,
    FlightNum          STRING,
    TailNum            STRING,
    ActualElapsedTime  INT,
    CRSElapsedTime     INT,
    AirTime            INT,
    ArrDelay           INT,
    DepDelay           INT,
    Origin             STRING,
    Dest               STRING,
    Distance           INT,
    TaxiIn             INT,
    TaxiOut            INT,
    Cancelled          TINYINT,
    CancellationCode   STRING,
    Diverted           TINYINT,
    CarrierDelay       INT,
    WeatherDelay       INT,
    NASDelay           INT,
    SecurityDelay      INT,
    LateAircraftDelay  INT
);

-- Show all tables
SHOW TABLES;


-- ============================================================
-- (b) INSERT / LOAD DATA FROM FLIGHT DATASET
-- ============================================================

-- Load 2007.csv (adjust local path as needed)
LOAD DATA LOCAL INPATH '/home/student/Desktop/2007.csv'
OVERWRITE INTO TABLE FlightInfo2007;

-- Load 2008.csv
LOAD DATA LOCAL INPATH '/home/student/Desktop/2008.csv'
OVERWRITE INTO TABLE FlightInfo2008;

-- ── Create a partitioned table for richer queries ──
CREATE TABLE IF NOT EXISTS myFlightInfo
(
    Year               SMALLINT,
    DayofMonth         TINYINT,
    DayOfWeek          TINYINT,
    DepTime            INT,
    ArrTime            INT,
    UniqueCarrier      STRING,
    FlightNum          STRING,
    AirTime            INT,
    ArrDelay           INT,
    DepDelay           INT,
    Origin             STRING,
    Dest               STRING,
    Cancelled          TINYINT,
    CancellationCode   STRING
)
COMMENT 'Partitioned Flight Info Table'
PARTITIONED BY (Month TINYINT)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
STORED AS RCFILE
TBLPROPERTIES (
    'creator'    = 'Student',
    'created_at' = 'Flight Reservation Assignment'
);

-- Insert data into partitions from FlightInfo2008
-- NOTE: Column count in SELECT must match table definition (14 non-partition cols)
INSERT OVERWRITE TABLE myFlightInfo PARTITION (Month=1)
SELECT
    Year, DayofMonth, DayOfWeek, DepTime, ArrTime,
    UniqueCarrier, FlightNum, AirTime, ArrDelay, DepDelay,
    Origin, Dest, Cancelled, CancellationCode
FROM FlightInfo2008
WHERE Month = 1;

INSERT INTO TABLE myFlightInfo PARTITION (Month=2)
SELECT
    Year, DayofMonth, DayOfWeek, DepTime, ArrTime,
    UniqueCarrier, FlightNum, AirTime, ArrDelay, DepDelay,
    Origin, Dest, Cancelled, CancellationCode
FROM FlightInfo2008
WHERE Month = 2;

INSERT INTO TABLE myFlightInfo PARTITION (Month=12)
SELECT
    Year, DayofMonth, DayOfWeek, DepTime, ArrTime,
    UniqueCarrier, FlightNum, AirTime, ArrDelay, DepDelay,
    Origin, Dest, Cancelled, CancellationCode
FROM FlightInfo2008
WHERE Month = 12;

-- Show partitions created
SHOW PARTITIONS myFlightInfo;

-- ── CTAS: Create subset tables for JFK→ORD flights on July 3 ──
CREATE TABLE IF NOT EXISTS myFlightInfo2007 AS
SELECT Year, Month, DepTime, ArrTime, FlightNum, Origin, Dest
FROM FlightInfo2007
WHERE (Month = 7 AND DayofMonth = 3)
  AND (Origin = 'JFK' AND Dest = 'ORD');

CREATE TABLE IF NOT EXISTS myFlightInfo2008 AS
SELECT Year, Month, DepTime, ArrTime, FlightNum, Origin, Dest
FROM FlightInfo2008
WHERE (Month = 7 AND DayofMonth = 3)
  AND (Origin = 'JFK' AND Dest = 'ORD');


-- ============================================================
-- (c) DISPLAY DATA FROM TABLE
-- ============================================================

-- Show all columns from 2007 (limit for readability)
SELECT * FROM FlightInfo2007 LIMIT 10;

-- Show all columns from 2008
SELECT * FROM FlightInfo2008 LIMIT 10;

-- Show the JFK→ORD subset tables
SELECT * FROM myFlightInfo2007;
SELECT * FROM myFlightInfo2008;

-- Show partitioned data
SELECT * FROM myFlightInfo LIMIT 20;

-- Describe table structure
DESCRIBE FlightInfo2008;
DESCRIBE EXTENDED FlightInfo2008;

-- Average departure delay per day of week (2008)
SELECT DayOfWeek, AVG(DepDelay) AS AvgDepDelay
FROM FlightInfo2008
GROUP BY DayOfWeek
ORDER BY DayOfWeek;


-- ============================================================
-- (d) CREATE INDEX
-- ============================================================

-- Create a COMPACT index on the Origin column of FlightInfo2008
-- FIX: Original code had mismatched case (flightinfo2008 vs FlightInfo2008) — corrected.
CREATE INDEX f08_index
ON TABLE FlightInfo2008 (Origin)
AS 'COMPACT'
WITH DEFERRED REBUILD;

-- Build the index (required after DEFERRED REBUILD)
ALTER INDEX f08_index ON FlightInfo2008 REBUILD;

-- Show indexes on the table
SHOW INDEXES ON FlightInfo2008;

-- Describe the auto-generated index table
DESCRIBE default__flightinfo2008_f08_index__;

-- Query using the index: count flights from a specific origin
SELECT Origin, COUNT(1) AS FlightCount
FROM FlightInfo2008
WHERE Origin = 'SYR'
GROUP BY Origin;

-- Check index offset data for 'SYR'
SELECT Origin, SIZE(_offsets) AS OffsetCount
FROM default__flightinfo2008_f08_index__
WHERE Origin = 'SYR';

-- Create a second index on FlightInfo2007 for Origin
CREATE INDEX f07_index
ON TABLE FlightInfo2007 (Origin)
AS 'COMPACT'
WITH DEFERRED REBUILD;

ALTER INDEX f07_index ON FlightInfo2007 REBUILD;

SHOW INDEXES ON FlightInfo2007;


-- ============================================================
-- (e) JOIN
-- ============================================================

-- ── INNER JOIN: flights that appear in BOTH years ──
SELECT
    m8.Year       AS Year_2008,
    m8.Month,
    m8.FlightNum,
    m8.Origin,
    m8.Dest,
    m7.Year       AS Year_2007,
    m7.Month      AS Month_2007,
    m7.FlightNum  AS FlightNum_2007,
    m7.Origin     AS Origin_2007,
    m7.Dest       AS Dest_2007
FROM myFlightInfo2008 m8
JOIN myFlightInfo2007 m7
  ON m8.FlightNum = m7.FlightNum;

-- ── FULL OUTER JOIN: all flights from both years ──
SELECT
    m8.FlightNum  AS FlightNum_2008,
    m8.Origin     AS Origin_2008,
    m8.Dest       AS Dest_2008,
    m7.FlightNum  AS FlightNum_2007,
    m7.Origin     AS Origin_2007,
    m7.Dest       AS Dest_2007
FROM myFlightInfo2008 m8
FULL OUTER JOIN myFlightInfo2007 m7
  ON m8.FlightNum = m7.FlightNum;

-- ── LEFT OUTER JOIN: all 2008 flights + matching 2007 flights ──
SELECT
    m8.Year, m8.Month, m8.FlightNum, m8.Origin, m8.Dest,
    m7.Year       AS Year_2007,
    m7.Month      AS Month_2007,
    m7.FlightNum  AS FlightNum_2007,
    m7.Origin     AS Origin_2007,
    m7.Dest       AS Dest_2007
FROM myFlightInfo2008 m8
LEFT OUTER JOIN myFlightInfo2007 m7
  ON m8.FlightNum = m7.FlightNum;

-- ── RIGHT OUTER JOIN: all 2007 flights + matching 2008 flights ──
SELECT
    m8.Year       AS Year_2008,
    m8.Month      AS Month_2008,
    m8.FlightNum  AS FlightNum_2008,
    m8.Origin     AS Origin_2008,
    m8.Dest       AS Dest_2008,
    m7.Year, m7.Month, m7.FlightNum, m7.Origin, m7.Dest
FROM myFlightInfo2008 m8
RIGHT OUTER JOIN myFlightInfo2007 m7
  ON m8.FlightNum = m7.FlightNum;


-- ============================================================
-- BONUS: Average departure delay per day in 2008 (using VIEW)
-- ============================================================

-- Create a view for average departure delay by day of week
CREATE VIEW IF NOT EXISTS avgDepDelay AS
SELECT DayOfWeek, AVG(DepDelay) AS AvgDelay
FROM FlightInfo2008
GROUP BY DayOfWeek;

-- Query the view
SELECT * FROM avgDepDelay
ORDER BY DayOfWeek;

-- ── Cleanup (uncomment to run) ──
-- DROP VIEW IF EXISTS avgDepDelay;
-- DROP INDEX IF EXISTS f08_index ON FlightInfo2008;
-- DROP INDEX IF EXISTS f07_index ON FlightInfo2007;
-- DROP TABLE IF EXISTS myFlightInfo2008;
-- DROP TABLE IF EXISTS myFlightInfo2007;
-- DROP TABLE IF EXISTS myFlightInfo;
-- DROP TABLE IF EXISTS FlightInfo2008;
-- DROP TABLE IF EXISTS FlightInfo2007;
-- DROP DATABASE IF EXISTS FlightDB CASCADE;
