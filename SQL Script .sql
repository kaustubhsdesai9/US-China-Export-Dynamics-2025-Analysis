SHOW VARIABLES LIKE 'local_infile';

CREATE TABLE imf_trade_stats (
    DATASET VARCHAR(50),
    SERIESCODE VARCHAR(100),
    OBS_MEASURE VARCHAR(20),
    COUNTRY VARCHAR(100),
    INDICATOR VARCHAR(255),
    COUNTERPART_COUNTRY VARCHAR(100),
    FREQUENCY VARCHAR(20),
    SCALE VARCHAR(50),
    `2025-M01` DECIMAL(15,2),
    `2025-M02` DECIMAL(15,2),
    `2025-M03` DECIMAL(15,2),
    `2025-M04` DECIMAL(15,2),
    `2025-M05` DECIMAL(15,2),
    `2025-M06` DECIMAL(15,2),
    `2025-M07` DECIMAL(15,2),
    `2025-M08` DECIMAL(15,2),
    `2025-M09` DECIMAL(15,2)
);



LOAD DATA LOCAL INFILE '/Volumes/sardesai /Data Projects /US - China Export Trends 2025/dataset_2026-01-22T09_13_54.102269717Z_DEFAULT_INTEGRATION_IMF.STA_IMTS_2025_DEC_VINTAGE_1.0.0.csv'
INTO TABLE `imf_trade_stats`
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
ENCLOSED BY '"'
LINES TERMINATED BY '\n'
;

## Creating a staging table 
CREATE TABLE exports_2025
LIKE imf_trade_stats
;

INSERT INTO exports_2025
SELECT *
FROM imf_trade_stats
;

DELETE FROM exports_2025 
LIMIT 1
;

## Total Montly Exports By Country 
## How did total exports evolve month-to-month in 2025?
## Data Viz will have  Clear month-to-month trends Easy country comparison, Interactive filters 
SELECT
    COUNTRY,
    SUM(`2025-M01`) AS Jan,
    SUM(`2025-M02`) AS Feb,
    SUM(`2025-M03`) AS Mar,
    SUM(`2025-M04`) AS Apr,
    SUM(`2025-M05`) AS May,
    SUM(`2025-M06`) AS Jun,
    SUM(`2025-M07`) AS Jul,
    SUM(`2025-M08`) AS Aug,
    SUM(`2025-M09`) AS Sep
FROM exports_2025
GROUP BY COUNTRY
;

## Growth from start to end period  (momentum) 
SELECT
    COUNTRY,
    SUM(`2025-M09`) - SUM(`2025-M04`) AS Q2_Q3_export_change
FROM exports_2025
GROUP BY COUNTRY
ORDER BY Q2_Q3_export_change DESC
;

## Export growth based on partners 
## Which country shows stronger export momentum in mid-2025 (Q2-Q3)? 
## Data viz shows Which country had the strongest export momentum ,How far ahead it was vs others,️ Whether momentum was positive or negative

SELECT
    COUNTRY,
    SUM(`2025-M09`) - SUM(`2025-M04`) AS Q2_Q3_export_change
FROM exports_2025
GROUP BY COUNTRY
ORDER BY Q2_Q3_export_change DESC
;

## Average Monthly Growth Rate 
SELECT
    COUNTRY,
    (SUM(`2025-M09`) - SUM(`2025-M04`)) / 5 AS avg_monthly_growth_Q2_Q3
FROM exports_2025
GROUP BY COUNTRY
;

##  How did exports change each month in 2025, and how volatile was that change by country?

SELECT
    COUNTRY,
    SUM(`2025-M02`) - SUM(`2025-M01`) AS Feb,
    SUM(`2025-M03`) - SUM(`2025-M02`) AS Mar,
    SUM(`2025-M04`) - SUM(`2025-M03`) AS Apr,
    SUM(`2025-M05`) - SUM(`2025-M04`) AS May,
    SUM(`2025-M06`) - SUM(`2025-M05`) AS Jun,
    SUM(`2025-M07`) - SUM(`2025-M06`) AS Jul,
    SUM(`2025-M08`) - SUM(`2025-M07`) AS Aug,
    SUM(`2025-M09`) - SUM(`2025-M08`) AS Sep
FROM exports_2025
GROUP BY COUNTRY
;

##Q1 vs Q2-Q3  volatility comparison 
## So for a country:
##	•	High value → very unstable exports (big swings up and down)
##	•	Low value → steady, predictable exports

SELECT
    COUNTRY,
    MAX(monthly_change) - MIN(monthly_change) AS volatility_range
FROM (
    SELECT COUNTRY, SUM(`2025-M02`) - SUM(`2025-M01`) AS monthly_change FROM exports_2025 GROUP BY COUNTRY
    UNION ALL
    SELECT COUNTRY, SUM(`2025-M03`) - SUM(`2025-M02`) FROM exports_2025 GROUP BY COUNTRY
    UNION ALL
    SELECT COUNTRY, SUM(`2025-M04`) - SUM(`2025-M03`) FROM exports_2025 GROUP BY COUNTRY
    UNION ALL
    SELECT COUNTRY, SUM(`2025-M05`) - SUM(`2025-M04`) FROM exports_2025 GROUP BY COUNTRY
    UNION ALL
    SELECT COUNTRY, SUM(`2025-M06`) - SUM(`2025-M05`) FROM exports_2025 GROUP BY COUNTRY
    UNION ALL
    SELECT COUNTRY, SUM(`2025-M07`) - SUM(`2025-M06`) FROM exports_2025 GROUP BY COUNTRY
    UNION ALL
    SELECT COUNTRY, SUM(`2025-M08`) - SUM(`2025-M07`) FROM exports_2025 GROUP BY COUNTRY
    UNION ALL
    SELECT COUNTRY, SUM(`2025-M09`) - SUM(`2025-M08`) FROM exports_2025 GROUP BY COUNTRY
) t
GROUP BY COUNTRY
;


## Which partner saw a decline or stagnation in exports in 2025?
## Interpretation Tip (For Reports)
## “Several bilateral export relationships experienced stagnation or decline in 2025, particularly involving [Country X] and [Partner Y], suggesting weakening demand or trade frictions despite overall export growth.”
SELECT
    COUNTRY,
    COUNTERPART_COUNTRY,
    SUM(`2025-M09`) - SUM(`2025-M01`) AS export_change
FROM exports_2025
GROUP BY COUNTRY, COUNTERPART_COUNTRY
HAVING export_change <= 0
ORDER BY export_change ASC
;

## ️Are export patterns diverging between advanced and emerging partners?
## Classify partners Advanced: EU, Japan, UK Emerging: India, Mexico
SELECT
    COUNTRY,
    CASE
        WHEN COUNTERPART_COUNTRY IN ('European Union (EU)', 'Japan', 'United Kingdom')
            THEN 'Advanced economies'
        WHEN COUNTERPART_COUNTRY IN ('India', 'Mexico')
            THEN 'Emerging economies'
    END AS partner_group,
    SUM(`2025-M09`) - SUM(`2025-M01`) AS export_growth
FROM exports_2025
WHERE COUNTERPART_COUNTRY IN (
    'European Union (EU)', 'Japan', 'United Kingdom',
    'India', 'Mexico'
)
GROUP BY COUNTRY, partner_group
;


##  For each counterpart country, which exporter dominates in 2025? 
## We compare total 2025 exports (Jan–Sep) by partne
SELECT
    COUNTERPART_COUNTRY,
    SUM(CASE WHEN COUNTRY = 'United States'
        THEN `2025-M01` + `2025-M02` + `2025-M03` + `2025-M04` +
             `2025-M05` + `2025-M06` + `2025-M07` + `2025-M08` + `2025-M09`
        ELSE 0 END
    ) AS us_exports_2025,
    SUM(CASE WHEN COUNTRY = 'China, People''s Republic of'
        THEN `2025-M01` + `2025-M02` + `2025-M03` + `2025-M04` +
             `2025-M05` + `2025-M06` + `2025-M07` + `2025-M08` + `2025-M09`
        ELSE 0 END
    ) AS china_exports_2025,
    CASE
        WHEN
            SUM(CASE WHEN COUNTRY = 'United States'
                THEN `2025-M01` + `2025-M02` + `2025-M03` + `2025-M04` +
                     `2025-M05` + `2025-M06` + `2025-M07` + `2025-M08` + `2025-M09`
                ELSE 0 END)
          >
            SUM(CASE WHEN COUNTRY = 'China, People''s Republic of'
                THEN `2025-M01` + `2025-M02` + `2025-M03` + `2025-M04` +
                     `2025-M05` + `2025-M06` + `2025-M07` + `2025-M08` + `2025-M09`
                ELSE 0 END)
        THEN 'United States'
        ELSE 'China'
    END AS dominant_exporter
FROM exports_2025
GROUP BY COUNTERPART_COUNTRY
;


##  Are there signs of trade diversion? US ↑ & China ↓; China ↑ & US ↓
## Growth measured from Jan → Sep 2025.
SELECT
    COUNTERPART_COUNTRY,
    SUM(CASE WHEN COUNTRY = 'United States'
        THEN `2025-M09` - `2025-M01` ELSE 0 END) AS us_change,
    SUM(CASE WHEN COUNTRY = 'China, People''s Republic of'
        THEN `2025-M09` - `2025-M01` ELSE 0 END) AS china_change,
    CASE
        WHEN
            SUM(CASE WHEN COUNTRY = 'United States'
                THEN `2025-M09` - `2025-M01` ELSE 0 END) > 0
        AND
            SUM(CASE WHEN COUNTRY = 'China, People''s Republic of'
                THEN `2025-M09` - `2025-M01` ELSE 0 END) < 0
        THEN 'US gaining, China losing'
        WHEN
            SUM(CASE WHEN COUNTRY = 'China, People''s Republic of'
                THEN `2025-M09` - `2025-M01` ELSE 0 END) > 0
        AND
            SUM(CASE WHEN COUNTRY = 'United States'
                THEN `2025-M09` - `2025-M01` ELSE 0 END) < 0
        THEN 'China gaining, US losing'
        ELSE 'No clear diversion'
    END AS trade_diversion_signal
FROM exports_2025
GROUP BY COUNTERPART_COUNTRY
ORDER BY
    CASE trade_diversion_signal
        WHEN 'US gaining, China losing' THEN 1
        WHEN 'China gaining, US losing' THEN 2
        ELSE 3
    END;
;



## Which partners show the largest export gap between the US and China? We compute the absolute difference in 2025 exports.
SELECT
    COUNTERPART_COUNTRY,
    SUM(CASE WHEN COUNTRY = 'United States'
        THEN `2025-M01` + `2025-M02` + `2025-M03` + `2025-M04` +
             `2025-M05` + `2025-M06` + `2025-M07` + `2025-M08` + `2025-M09`
        ELSE 0 END
    ) AS us_exports_2025,
    SUM(CASE WHEN COUNTRY = 'China, People''s Republic of'
        THEN `2025-M01` + `2025-M02` + `2025-M03` + `2025-M04` +
             `2025-M05` + `2025-M06` + `2025-M07` + `2025-M08` + `2025-M09`
        ELSE 0 END
    ) AS china_exports_2025,
    ABS(
        SUM(CASE WHEN COUNTRY = 'United States'
            THEN `2025-M01` + `2025-M02` + `2025-M03` + `2025-M04` +
                 `2025-M05` + `2025-M06` + `2025-M07` + `2025-M08` + `2025-M09`
            ELSE 0 END)
      -
        SUM(CASE WHEN COUNTRY = 'China, People''s Republic of'
            THEN `2025-M01` + `2025-M02` + `2025-M03` + `2025-M04` +
                 `2025-M05` + `2025-M06` + `2025-M07` + `2025-M08` + `2025-M09`
            ELSE 0 END)
    ) AS export_gap
FROM exports_2025
GROUP BY COUNTERPART_COUNTRY
;


## Were there any clear turning points (peaks or troughs) in 2025? 

SELECT
    COUNTRY,
    SUM(`2025-M02`) - SUM(`2025-M01`) AS d_M02,
    SUM(`2025-M03`) - SUM(`2025-M02`) AS d_M03,
    SUM(`2025-M04`) - SUM(`2025-M03`) AS d_M04,
    SUM(`2025-M05`) - SUM(`2025-M04`) AS d_M05,
    SUM(`2025-M06`) - SUM(`2025-M05`) AS d_M06,
    SUM(`2025-M07`) - SUM(`2025-M06`) AS d_M07,
    SUM(`2025-M08`) - SUM(`2025-M07`) AS d_M08,
    SUM(`2025-M09`) - SUM(`2025-M08`) AS d_M09
FROM exports_2025
GROUP BY COUNTRY
;

