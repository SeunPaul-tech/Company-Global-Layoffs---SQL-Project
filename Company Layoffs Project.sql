SELECT *
FROM layoffs;

-- REMOVE DUPLICATES
-- STANDARDIZE THE DATA
-- DEAL WITH NULL VALUES

--CHECKING FOR DUPLICATE VALUES
SELECT *,
	ROW_NUMBER() OVER(
	PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, 
	date, stage, country, funds_raised_millions) AS row_num 
FROM layoffs;

WITH layoffs_cte AS (
	SELECT *,
	ROW_NUMBER() OVER(
	PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, 
	date, stage, country, funds_raised_millions) AS row_num 
FROM layoffs
)
SELECT * 
FROM layoffs_cte
WHERE row_num > 1;


-- INSERTING VALUES INTO LAYOFFS2 TABLE FROM LAYOFFS TABLE
INSERT INTO layoffs2
SELECT *,
	ROW_NUMBER() OVER(
	PARTITION BY company, location, industry, total_laid_off, percentage_laid_off, 
	date, stage, country, funds_raised_millions) AS row_num 
FROM layoffs;

-- DELETING DUPLICATE VALUES
DELETE
FROM layoffs2
WHERE row_num > 1;

-- DATA STANDARDIZATION
SELECT TRIM(company)
FROM layoffs2

UPDATE layoffs2
SET company = TRIM(company)
--CHECKING THE DISTINT INDUSTRY
SELECT DISTINCT industry
FROM layoffs2

UPDATE layoffs2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

-- SELECT distinct industry
-- FROM layoffs2
-- WHERE industry like '%crypto%'

SELECT trim(trailing '.' from country)
FROM layoffs2
where country like 'United States%'

UPDATE layoffs2
SET country =  trim(trailing '.' from country)
where country like 'United States%';

-- DELETING total_laid_off AND perceNtage_laid_off ROWS WITH NULL VALUES
DELETE 
FROM layoffs2
WHERE total_laid_off IS NULL
and percentage_laid_off IS NULL;


-- 1. Overall Layoff Statistics
SELECT *
FROM layoffs2


	-- The total lay off
SELECT SUM(total_laid_off) AS total_laid_off
FROM layoffs2 -- 383,659

	-- AVERAGE LAID OFF PER EVENT
SELECT ROUND(AVG(total_laid_off),0) AS avg_laid_off
FROM layoffs2 -- 237 LAY OFFS PER EVENT ON AVERAGE

-- Largest layoff events
SELECT 
	company,
	total_laid_off
FROM layoffs2
WHERE total_laid_off IS NOT NULL
ORDER BY 2 DESC
LIMIT 10; -- GOOGLE HAS THE HIGHEST LAID OFF EVENT OF 12K EMPLOYEES

-- 2. Companies Most Affected
-- Companies with the most layoffs
SELECT 
	company, 
	SUM(total_laid_off) AS total_laid_off
FROM layoffs2
	WHERE total_laid_off IS NOT NULL
GROUP BY 1
ORDER BY 2 DESC -- AMAZON HAS THE HIGHEST LAID OFF OF 18K+ EMPLOYEES ACROSS BOARDS

-- Companies with multiple layoff events
SELECT
    company,
    COUNT(*) AS layoff_events
FROM layoffs2
GROUP BY company
ORDER BY layoff_events DESC
LIMIT 10;

-- 3. Industry Analysis
-- Industries with the highest layoffs
SELECT 
	industry,
	SUM(total_laid_off) AS most_laidoff_ind
FROM layoffs2
WHERE industry IS NOT NULL
GROUP BY industry
ORDER BY most_laidoff_ind DESC
LIMIT 10; -- CONSUMER INDUSTRY HAS THE HIGHEST LAID OFFS WITH 44K+ FOLLOWED BY RETAIL WITH 43K+

-- Average layoffs by industry
SELECT 
	industry,
	ROUND(AVG(total_laid_off),0) AS avg_laidoff_ind
FROM layoffs2
WHERE (industry IS NOT NULL AND industry != '')
GROUP BY 1
ORDER BY avg_laidoff_ind DESC
LIMIT 3; -- HARDWARE INDUSTRY HAS THE HIGHEST AVERAGE LAYOFFS OF 1,383 
		-- 	LAYOFFS FOLLOWED BY CONSUMER INDUSTRIES AND OTHERS

-- Industries experiencing complete shutdowns
SELECT 
	industry,
	COUNT(*) AS shutdowns
FROM layoffs2
WHERE percentage_laid_off = 1
GROUP BY 1
ORDER BY shutdowns DESC;

-- 4. Geographic Analysis
-- Layoffs by country
SELECT 
	country,
	SUM(total_laid_off) AS total_laid_off
FROM layoffs2
WHERE total_laid_off IS NOT NULL
GROUP BY 1
ORDER BY total_laid_off DESC
LIMIT 10; -- United States is the country that has the highest layoffs events

-- Layoffs by location
SELECT 
	location,
	SUM(total_laid_off) AS total_laid_off
FROM layoffs2
WHERE total_laid_off IS NOT NULL
GROUP BY 1
ORDER BY total_laid_off DESC
LIMIT 10; -- SF Bay Area has over 125k layoffs

-- Top cities affected
SELECT 
	location,
	SUM(total_laid_off) AS total_laid_off
FROM layoffs2
WHERE total_laid_off IS NOT NULL
GROUP BY 1
ORDER BY total_laid_off DESC
LIMIT 10; -- SF Bay Area has over 125k layoffs

-- DROPPING THE ROW NUM COLUMN
ALTER TABLE layoffs2
DROP COLUMN row_num;

-- Top cities affected
SELECT location,
	COUNT(*) AS top_cities
FROM layoffs2
GROUP BY 1
ORDER BY top_cities DESC
LIMIT 5; -- SF Bay Area WITH 527 COUNTS

-- 5. Time-Series Analysis
-- Layoffs by year
SELECT 
	EXTRACT(year FROM date) AS year,
	SUM(total_laid_off) AS total_laid_off
FROM layoffs2
WHERE EXTRACT(year FROM date) IS NOT NULL
GROUP BY year
ORDER BY total_laid_off DESC; -- Year 2022 has the highest layoffs of 160K+ with the lowest been 2021 with 15k+


-- Layoffs by month
SELECT 
	-- TO_CHAR(date, 'YYYY-MM') AS month,
	DATE_TRUNC('MONTH', date) AS month,
	SUM(total_laid_off) AS total_laid_off
FROM layoffs2
GROUP BY 1
ORDER BY total_laid_off DESC
LIMIT 10; -- JANUARY 1ST 2023 RECORDED THE HIGHEST LAYOFFS BY MONTH (84K+ LAYOFFS)

-- Rolling monthly layoffs
	WITH monthly AS (
	SELECT 
		DATE_TRUNC('MONTH', date) AS month,
		SUM(total_laid_off) AS total_layoffs
	FROM layoffs2
	WHERE DATE_TRUNC('MONTH', date) IS NOT NULL
	GROUP BY 1
	)
	SELECT 
		month,
		total_layoffs,
		SUM(total_layoffs) OVER(ORDER BY month) AS cummulative_layoffs
	FROM monthly; -- this code shows how the layoffs increase year by year; showing the total layoffs month-over-month


-- 6. Company Stage Analysis
-- Layoffs by funding stage
SELECT 
	stage,
	SUM(total_laid_off) AS total_layoffs
FROM layoffs
GROUP BY 1
ORDER BY 2 DESC; -- Post-IPO has the highest layoffs with over 204k+ layoffs followed by unknown and acquired.

-- 7. Funding vs Layoffs
-- Companies that raised the most money
SELECT 
	company,
	SUM(funds_raised_millions) AS total_money_raised,
	SUM(total_laid_off) AS total_layoffs
FROM layoffs
GROUP BY 1
HAVING SUM(funds_raised_millions) IS NOT NULL AND SUM(total_laid_off) IS NOT NULL
ORDER BY 3 DESC;

-- 9. Ranking Analysis (Window Functions)
-- Top 5 companies by layoffs each year

-- WITH company_cte AS (
-- 	SELECT 
-- 		company,
-- 		EXTRACT(year FROM date) AS year,
-- 		SUM(total_laid_off) AS total_layoffs
-- 	FROM layoffs
-- 	GROUP BY company, year
-- )
-- SELECT *
-- FROM (
-- 	SELECT *,
-- 	DENSE_RANK() OVER(
-- 	PARTITION BY year ORDER BY total_layoffs DESC
-- 	) AS ranking
-- 	FROM company_cte
-- ) x
-- WHERE ranking <= 5;

WITH company_year AS (
SELECT 
	company,
	EXTRACT(YEAR FROM date) AS year,
	SUM(total_laid_off) AS total_layoffs
FROM layoffs
GROUP BY company, 2
), 
ranked AS
(SELECT 
		company,
		year,
		total_layoffs,
		DENSE_RANK() OVER(
		PARTITION BY year 
		ORDER BY total_layoffs DESC) AS ranking
FROM company_year
WHERE total_layoffs IS NOT NULL AND year IS NOT NULL
)
SELECT 
	company,
	year,
	total_layoffs,
	ranking
FROM ranked
WHERE ranking <= 5
ORDER BY total_layoffs DESC, ranking;-- Google recorded the highest layoffs in 2023 with 12000 layoffs with ranking 1.

-- Top 5 industries by layoffs each year
WITH industry_cte AS (
SELECT  
	industry,
	EXTRACT(YEAR FROM date) AS year,
	SUM(total_laid_off) AS total_layoffs
FROM layoffs
GROUP BY industry, 2
	),
ranked1 AS(
SELECT
	industry,
	year,
	total_layoffs,
	DENSE_RANK() OVER(
	PARTITION BY year 
	ORDER BY total_layoffs DESC) AS ranking
FROM industry_cte
)
SELECT 
	*
FROM ranked1
WHERE total_layoffs IS NOT NULL 
AND ranking <= 5;-- Transportation Industry recorded the highest layoffs in the year 2020 with 14,656 layoffs ranking 1.

-- Top 5 stages by layoffs each year
WITH stage_cte AS (
SELECT  
	stage,
	EXTRACT(YEAR FROM date) AS year,
	SUM(total_laid_off) AS total_layoffs
FROM layoffs
GROUP BY stage, 2
	),
ranked2 AS(
SELECT
	stage,
	year,
	total_layoffs,
	DENSE_RANK() OVER(
	PARTITION BY year 
	ORDER BY total_layoffs DESC) AS ranking
FROM stage_cte
)
SELECT 
	*
FROM ranked2
WHERE total_layoffs IS NOT NULL 
AND ranking <= 5; -- Post-IPO stages in 2020 recorded the highest layoff of 22672 with a ranking of 1

-- Adding additional columns

-- adding column total_employee_before to the layoffs table
-- ALTER TABLE layoffs
-- ADD COLUMN total_employee_before int;

-- UPDATE layoffs
-- SET total_employee_before = ROUND(total_laid_off
-- 	/NULLIF(percentage_laid_off,0)) 

-- -- adding column total_employees_remaining to the layoffs table
-- ALTER TABLE layoffs
-- ADD COLUMN total_employees_remaining INT;

-- UPDATE layoffs
-- SET total_employees_remaining = ROUND(total_laid_off/
-- 	NULLIF(percentage_laid_off,0)) - total_laid_off;

-- -- adding column total_employees_remaining to the layoffs table
-- ALTER TABLE layoffs
-- ADD COLUMN percentage_remaining INT;
	
-- UPDATE layoffs
-- SET percentage_remaining = 100-(percentage_laid_off * 100);

-- SELECT *
-- FROM layoffs;


-- total employees before layoff
-- Creating views table for layoffs 
CREATE VIEW layoff_view AS
	(
	SELECT *, 
	ROUND(total_laid_off/NULLIF(percentage_laid_off,0)) AS total_employee_before,
	ROUND(total_laid_off/NULLIF(percentage_laid_off,0)) - total_laid_off AS total_employees_remaining,
	100-(percentage_laid_off * 100) AS percentage_remaining,
	1 - percentage_laid_off AS retention_rate,
	CASE
    WHEN percentage_laid_off < 0.10 THEN 'Low'
    WHEN percentage_laid_off < 0.30 THEN 'Medium'
    WHEN percentage_laid_off < 0.50 THEN 'High'
    ELSE 'Critical'
END AS layoff_severity
	FROM layoffs2
	);
-- DROP VIEW layoff_view
-- retrieving information from the view table
SELECT * 
FROM layoff_view;

-- Which companies had the largest workforce before layoffs?
SELECT 
	company,
	SUM(total_employee_before) AS total_employee_before,
	SUM(total_laid_off) AS total_layoff
FROM layoff_view
GROUP BY company
	HAVING SUM(total_laid_off) IS NOT NULL 
	AND SUM(total_employee_before) IS NOT NULL
ORDER BY total_employee_before DESC; -- "Large tech firms like Amazon, salesfoce 
						-- and google, etc. accounted for the highest number of layoffs, 
                        -- but smaller startups often experienced more severe workforce reductions."

-- Layoff Severity by Industry
SELECT
    industry,
    layoff_severity,
    COUNT(*) AS industry_count
FROM layoff_view
GROUP BY industry, layoff_severity
ORDER BY industry_count DESC; -- The Finance industry had the highest proportion 
								-- of critical layoffs (total workforce shutdowns 
								-- accounting for 110 companies in the finance sector).

-- 3. Workforce Retention Analysis
SELECT 
	industry, 
	AVG(retention_rate) AS avg_retention
FROM layoff_view
WHERE industry IS NOT NULL
GROUP BY industry
ORDER BY avg_retention DESC; -- Manufacturing companies has the higheset retention rate 
							--	compared to technology and other firms, having a 95% retention rate."

-- Funding vs Layoffs
SELECT
    company,
	AVG(funds_raised_millions) AS funds_raised,
    SUM(total_laid_off) AS total_layoffs
FROM layoff_view
GROUP BY 1
	HAVING SUM(total_laid_off) IS NOT NULL
	AND AVG(funds_raised_millions) IS NOT NULL
ORDER BY funds_raised DESC;-- Netflix has the highest funding on the average with a total of 505 layoffs. Companies with 
-- over $20m in funding has many of their employees laid off.

SELECT
    stage,
    AVG(percentage_laid_off) AS avg_layoff_pct
FROM layoffs
where stage is not null
GROUP BY stage
ORDER BY avg_layoff_pct DESC;
-- Seed stage startups experiences higher workforce reduction percentages, 
-- among other stags accounting for 0.7% overall; this shows that early-stage startups 
-- are more susceptible to shutdowns than late stage or established companies.


-- ALTER TABLE layoffs
-- DROP COLUMN percentage_remaining