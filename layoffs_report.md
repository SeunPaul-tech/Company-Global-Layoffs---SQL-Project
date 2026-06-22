# LAYOFFS DATA ANALYSIS REPORT (POSTGRESQL)
### *A Business Intelligence Study on Global Workforce Reductions*

---

## 1. Executive Summary

This report presents an exploratory and analytical review of global tech layoffs using SQL-based data cleaning, transformation, and analysis in PostgreSQL. The objective of this study is to uncover patterns behind workforce reductions across companies, industries, geographies, funding stages, and time periods.

The dataset reveals that layoffs were not random events but were heavily concentrated among large technology firms, post-IPO companies, and specific industries such as Consumer, Retail, and Hardware. The United States—particularly the San Francisco Bay Area—emerged as the global epicenter of layoffs. The year 2022 marked the peak of global layoffs, signaling a major shift in economic and corporate restructuring trends.

Key companies such as Amazon, Google, and others contributed significantly to total workforce reductions, reflecting large-scale restructuring across mature tech organizations.

---

## 2. Objectives of the Analysis

The analysis was conducted to answer the following business questions:

- What is the overall scale of global layoffs?
- Which companies are most affected?
- Which industries experienced the highest workforce reductions?
- Which geographic regions were most impacted?
- How did layoffs evolve over time?
- Is there a relationship between funding, company stage, and layoffs?
- What patterns emerge when analyzing layoff severity?

---

## 3. Data Preparation and Cleaning

A significant portion of the analysis focused on ensuring data quality and consistency before performing business insights.

### 3.1 Duplicate Removal

Duplicate records were identified using `ROW_NUMBER()` partitioned across all key attributes. A staging table (`layoffs2`) was created to safely remove duplicates, and all entries where `row_num > 1` were deleted.

```sql
-- Identify duplicates
WITH layoffs_cte AS (
    SELECT *,
        ROW_NUMBER() OVER(
            PARTITION BY company, location, industry, total_laid_off, percentage_laid_off,
            date, stage, country, funds_raised_millions
        ) AS row_num
    FROM layoffs
)
SELECT *
FROM layoffs_cte
WHERE row_num > 1;

-- Stage into working table
INSERT INTO layoffs2
SELECT *,
    ROW_NUMBER() OVER(
        PARTITION BY company, location, industry, total_laid_off, percentage_laid_off,
        date, stage, country, funds_raised_millions
    ) AS row_num
FROM layoffs;

-- Remove duplicates
DELETE
FROM layoffs2
WHERE row_num > 1;
```

---

### 3.2 Data Standardization

To ensure consistency across categorical fields, company names were trimmed of extra spaces, industry values such as "CryptoCurrency" were standardized to "Crypto", and country names were cleaned by removing trailing punctuation (e.g., "United States." → "United States").

```sql
-- Trim whitespace from company names
UPDATE layoffs2
SET company = TRIM(company);

-- Normalize industry labels
UPDATE layoffs2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

-- Remove trailing punctuation from country names
UPDATE layoffs2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%';
```

---

### 3.3 Handling Missing Values

Records where both `total_laid_off` and `percentage_laid_off` were NULL were removed, ensuring that only meaningful layoff events were analyzed.

```sql
DELETE
FROM layoffs2
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;
```

---

## 4. Exploratory Data Analysis (EDA)

---

### 4.1 Overall Layoff Statistics

- **Total layoffs recorded:** ~383,659 employees
- **Average layoffs per event:** ~237 employees
- The largest single layoff event reached **12,000 employees** (Google among the highest contributors).

> **Insight:** Layoffs are highly skewed — while many events are small, a few massive layoffs significantly drive total impact.

```sql
-- Total layoffs
SELECT SUM(total_laid_off) AS total_laid_off
FROM layoffs2;
-- Result: 383,659

-- Average layoffs per event
SELECT ROUND(AVG(total_laid_off), 0) AS avg_laid_off
FROM layoffs2;
-- Result: ~237 layoffs per event

-- Top 10 largest single layoff events
SELECT
    company,
    total_laid_off
FROM layoffs2
WHERE total_laid_off IS NOT NULL
ORDER BY total_laid_off DESC
LIMIT 10;
-- Google recorded the largest single event: 12,000 employees
```

---

### 4.2 Companies Most Affected

- Amazon recorded one of the highest cumulative layoffs (~18,000+ across segments).
- Other major tech firms also showed repeated restructuring patterns.
- Large tech conglomerates experienced **repeated layoff rounds**, not isolated events.
- Some companies appear multiple times in the dataset, indicating continuous restructuring cycles and phased workforce optimization strategies.

```sql
-- Companies with the highest cumulative layoffs
SELECT
    company,
    SUM(total_laid_off) AS total_laid_off
FROM layoffs2
WHERE total_laid_off IS NOT NULL
GROUP BY company
ORDER BY total_laid_off DESC;
-- Amazon leads with 18,000+ total layoffs

-- Companies with the most layoff events (frequency)
SELECT
    company,
    COUNT(*) AS layoff_events
FROM layoffs2
GROUP BY company
ORDER BY layoff_events DESC
LIMIT 10;
```

---

### 4.3 Industry Analysis

**Industries with Highest Total Layoffs:**
- Consumer Industry: ~44,000+ layoffs
- Retail Industry: ~43,000+ layoffs

**Industries with Highest Average Layoffs per Event:**
- Hardware Industry: ~1,383 average layoffs per event

**Full Shutdown Analysis** — Industries with 100% workforce reduction (`percentage_laid_off = 1`) were concentrated in startup-heavy sectors and early-stage venture-backed firms, with Finance-related startups showing the highest shutdown frequency.

> **Insight:** Industries with high operational costs and low revenue stability experienced the most severe workforce contractions.

```sql
-- Industries with the highest total layoffs
SELECT
    industry,
    SUM(total_laid_off) AS most_laidoff_ind
FROM layoffs2
WHERE industry IS NOT NULL
GROUP BY industry
ORDER BY most_laidoff_ind DESC
LIMIT 10;
-- Consumer: 44K+, Retail: 43K+

-- Industries with the highest average layoffs per event
SELECT
    industry,
    ROUND(AVG(total_laid_off), 0) AS avg_laidoff_ind
FROM layoffs2
WHERE industry IS NOT NULL AND industry != ''
GROUP BY industry
ORDER BY avg_laidoff_ind DESC
LIMIT 3;
-- Hardware industry averages 1,383 layoffs per event

-- Industries with the most complete shutdowns
SELECT
    industry,
    COUNT(*) AS shutdowns
FROM layoffs2
WHERE percentage_laid_off = 1
GROUP BY industry
ORDER BY shutdowns DESC;
```

---

### 4.4 Geographic Analysis

- The **United States** recorded the highest total layoffs globally.
- The **San Francisco Bay Area** alone accounted for ~125,000+ layoffs.
- Tech hubs dominated the dataset, with layoffs highly concentrated in global tech ecosystems, especially Silicon Valley.

```sql
-- Layoffs by country
SELECT
    country,
    SUM(total_laid_off) AS total_laid_off
FROM layoffs2
WHERE total_laid_off IS NOT NULL
GROUP BY country
ORDER BY total_laid_off DESC
LIMIT 10;

-- Layoffs by city / location
SELECT
    location,
    SUM(total_laid_off) AS total_laid_off
FROM layoffs2
WHERE total_laid_off IS NOT NULL
GROUP BY location
ORDER BY total_laid_off DESC
LIMIT 10;
-- SF Bay Area: 125K+ layoffs

-- Cities with the most layoff events (frequency)
SELECT
    location,
    COUNT(*) AS top_cities
FROM layoffs2
GROUP BY location
ORDER BY top_cities DESC
LIMIT 5;
-- SF Bay Area leads with 527 events
```

---

### 4.5 Time-Series Analysis

**Annual Trends:**
- **2022:** Peak layoff year (~160,000+ layoffs)
- **2021:** Lowest recorded layoffs (~15,000+)

**Monthly Trends:**
- Highest spike: January 2023 (~84,000 layoffs)

Rolling monthly analysis shows a sharp upward trajectory in layoffs beginning mid-2021 and peaking through 2022–2023, reflecting post-pandemic restructuring, interest rate increases, and over-hiring correction cycles in tech.

```sql
-- Layoffs by year
SELECT
    EXTRACT(YEAR FROM date) AS year,
    SUM(total_laid_off) AS total_laid_off
FROM layoffs2
WHERE EXTRACT(YEAR FROM date) IS NOT NULL
GROUP BY year
ORDER BY total_laid_off DESC;
-- 2022: 160K+ (highest); 2021: 15K+ (lowest)

-- Top months by total layoffs
SELECT
    DATE_TRUNC('MONTH', date) AS month,
    SUM(total_laid_off) AS total_laid_off
FROM layoffs2
GROUP BY month
ORDER BY total_laid_off DESC
LIMIT 10;
-- January 2023: 84K+ layoffs (highest single month)

-- Rolling cumulative layoffs month over month
WITH monthly AS (
    SELECT
        DATE_TRUNC('MONTH', date) AS month,
        SUM(total_laid_off) AS total_layoffs
    FROM layoffs2
    WHERE DATE_TRUNC('MONTH', date) IS NOT NULL
    GROUP BY month
)
SELECT
    month,
    total_layoffs,
    SUM(total_layoffs) OVER (ORDER BY month) AS cumulative_layoffs
FROM monthly;
```

---

### 4.6 Company Stage Analysis

- Post-IPO companies experienced the highest layoffs (~204,000+).
- Acquired and private companies followed.
- Seed-stage startups experienced the highest proportional workforce reductions, indicating early-stage companies are more susceptible to full shutdowns.

> **Insight:** Mature companies reduced their workforce aggressively after rapid expansion periods, while seed-stage companies faced existential risk.

```sql
-- Layoffs by funding stage
SELECT
    stage,
    SUM(total_laid_off) AS total_layoffs
FROM layoffs
GROUP BY stage
ORDER BY total_layoffs DESC;
-- Post-IPO: 204K+, followed by Unknown and Acquired

-- Average layoff percentage by funding stage
SELECT
    stage,
    AVG(percentage_laid_off) AS avg_layoff_pct
FROM layoffs
WHERE stage IS NOT NULL
GROUP BY stage
ORDER BY avg_layoff_pct DESC;
-- Seed-stage startups experience the highest proportional workforce reduction (~70%)
```

---

### 4.7 Funding vs. Layoffs Relationship

High funding does **not** protect against layoffs. Companies with significant funding rounds still implemented large-scale layoffs (e.g., Netflix showed both strong funding and workforce reduction activity). This suggests layoffs were driven more by profitability pressure, investor expectations, and market correction cycles than by funding availability.

```sql
-- Companies that raised the most money vs. total layoffs
SELECT
    company,
    SUM(funds_raised_millions) AS total_money_raised,
    SUM(total_laid_off) AS total_layoffs
FROM layoffs
GROUP BY company
HAVING SUM(funds_raised_millions) IS NOT NULL
  AND SUM(total_laid_off) IS NOT NULL
ORDER BY total_layoffs DESC;

-- Average funding raised by company, with layoff count
SELECT
    company,
    AVG(funds_raised_millions) AS funds_raised,
    SUM(total_laid_off) AS total_layoffs
FROM layoff_view
GROUP BY company
HAVING SUM(total_laid_off) IS NOT NULL
  AND AVG(funds_raised_millions) IS NOT NULL
ORDER BY funds_raised DESC;
-- Netflix has the highest average funding with 505 total layoffs
-- Companies with over $20M in funding still saw large-scale workforce reductions

-- Correlation: funds raised vs. percentage laid off
SELECT
    ROUND(
        CORR(funds_raised_millions, percentage_laid_off)::NUMERIC, 4
    ) AS correlation_funding_vs_pct_laid_off
FROM layoffs2
WHERE funds_raised_millions IS NOT NULL
  AND percentage_laid_off IS NOT NULL;

-- Funding tier vs. average layoff percentage
SELECT
    CASE
        WHEN funds_raised_millions < 10   THEN 'Under $10M'
        WHEN funds_raised_millions < 50   THEN '$10M – $50M'
        WHEN funds_raised_millions < 200  THEN '$50M – $200M'
        WHEN funds_raised_millions < 1000 THEN '$200M – $1B'
        ELSE 'Over $1B'
    END AS funding_tier,
    COUNT(*)                                     AS company_count,
    ROUND(AVG(percentage_laid_off)::NUMERIC, 4)  AS avg_pct_laid_off,
    ROUND(AVG(total_laid_off)::NUMERIC, 0)       AS avg_total_laid_off
FROM layoffs2
WHERE funds_raised_millions IS NOT NULL
  AND percentage_laid_off IS NOT NULL
GROUP BY funding_tier
ORDER BY avg_pct_laid_off DESC;
```

---

### 4.8 Workforce Retention & Severity Analysis

A custom view (`layoff_view`) was created to compute estimated workforce before layoffs, remaining workforce, retention rate, and a layoff severity classification.

**Severity Classification:**

| Label | Threshold |
|---|---|
| Low | < 10% of workforce |
| Medium | 10% – 30% |
| High | 30% – 50% |
| Critical | 50%+ or full shutdown |

**Key Findings:**
- The Finance industry had the highest number of critical layoffs (110 companies with complete shutdowns).
- Manufacturing showed the highest retention rates (~95%).

```sql
-- Create the enriched view
CREATE VIEW layoff_view AS (
    SELECT *,
        ROUND(total_laid_off / NULLIF(percentage_laid_off, 0))        AS total_employee_before,
        ROUND(total_laid_off / NULLIF(percentage_laid_off, 0))
            - total_laid_off                                           AS total_employees_remaining,
        100 - (percentage_laid_off * 100)                             AS percentage_remaining,
        1 - percentage_laid_off                                        AS retention_rate,
        CASE
            WHEN percentage_laid_off < 0.10 THEN 'Low'
            WHEN percentage_laid_off < 0.30 THEN 'Medium'
            WHEN percentage_laid_off < 0.50 THEN 'High'
            ELSE 'Critical'
        END AS layoff_severity
    FROM layoffs2
);

-- Companies with the largest workforces before layoffs
SELECT
    company,
    SUM(total_employee_before) AS total_employee_before,
    SUM(total_laid_off) AS total_layoff
FROM layoff_view
GROUP BY company
HAVING SUM(total_laid_off) IS NOT NULL
  AND SUM(total_employee_before) IS NOT NULL
ORDER BY total_employee_before DESC;
-- Large tech firms (Amazon, Salesforce, Google) had the largest headcounts;
-- smaller startups often experienced more severe proportional reductions

-- Layoff severity distribution by industry
SELECT
    industry,
    layoff_severity,
    COUNT(*) AS industry_count
FROM layoff_view
GROUP BY industry, layoff_severity
ORDER BY industry_count DESC;
-- Finance sector: 110 companies classified as Critical

-- Average workforce retention rate by industry
SELECT
    industry,
    AVG(retention_rate) AS avg_retention
FROM layoff_view
WHERE industry IS NOT NULL
GROUP BY industry
ORDER BY avg_retention DESC;
-- Manufacturing leads with ~95% retention rate

-- Severity distribution vs. average funding
SELECT
    layoff_severity,
    COUNT(*)                                         AS company_events,
    ROUND(AVG(funds_raised_millions)::NUMERIC, 2)   AS avg_funding_millions,
    ROUND(AVG(total_laid_off)::NUMERIC, 0)          AS avg_total_laid_off
FROM layoff_view
WHERE funds_raised_millions IS NOT NULL
GROUP BY layoff_severity
ORDER BY avg_funding_millions DESC;
```

---

### 4.9 Ranking Insights

- **2023:** Google ranked #1 in layoffs (~12,000)
- **2020:** Transportation industry dominated during the early pandemic period
- Post-IPO stage consistently ranked highest across multiple years

```sql
-- Top 5 companies by layoffs per year
WITH company_year AS (
    SELECT
        company,
        EXTRACT(YEAR FROM date) AS year,
        SUM(total_laid_off) AS total_layoffs
    FROM layoffs
    GROUP BY company, year
),
ranked AS (
    SELECT
        company,
        year,
        total_layoffs,
        DENSE_RANK() OVER (
            PARTITION BY year
            ORDER BY total_layoffs DESC
        ) AS ranking
    FROM company_year
    WHERE total_layoffs IS NOT NULL AND year IS NOT NULL
)
SELECT company, year, total_layoffs, ranking
FROM ranked
WHERE ranking <= 5
ORDER BY year, ranking;
-- Google: #1 in 2023 with 12,000 layoffs

-- Top 5 industries by layoffs per year
WITH industry_cte AS (
    SELECT
        industry,
        EXTRACT(YEAR FROM date) AS year,
        SUM(total_laid_off) AS total_layoffs
    FROM layoffs
    GROUP BY industry, year
),
ranked1 AS (
    SELECT
        industry,
        year,
        total_layoffs,
        DENSE_RANK() OVER (
            PARTITION BY year
            ORDER BY total_layoffs DESC
        ) AS ranking
    FROM industry_cte
)
SELECT *
FROM ranked1
WHERE total_layoffs IS NOT NULL AND ranking <= 5;
-- Transportation was #1 in 2020 with 14,656 layoffs

-- Top 5 funding stages by layoffs per year
WITH stage_cte AS (
    SELECT
        stage,
        EXTRACT(YEAR FROM date) AS year,
        SUM(total_laid_off) AS total_layoffs
    FROM layoffs
    GROUP BY stage, year
),
ranked2 AS (
    SELECT
        stage,
        year,
        total_layoffs,
        DENSE_RANK() OVER (
            PARTITION BY year
            ORDER BY total_layoffs DESC
        ) AS ranking
    FROM stage_cte
)
SELECT *
FROM ranked2
WHERE total_layoffs IS NOT NULL AND ranking <= 5;
-- Post-IPO stage in 2020: 22,672 layoffs (ranked #1)
```

---

## 5. Key Business Insights

| # | Insight |
|---|---|
| 1 | **Layoffs are concentrated in large tech ecosystems** — Silicon Valley drove global workforce reductions. |
| 2 | **Economic cycles strongly influence workforce decisions** — Layoffs peaked during macroeconomic tightening (2022–2023). |
| 3 | **Company maturity increases exposure to layoffs** — Post-IPO companies were most affected due to scaling corrections. |
| 4 | **Funding is not a protective factor** — High-funded companies still implemented layoffs, indicating strategic restructuring. |
| 5 | **Industry structure matters** — Consumer, Retail, and Hardware sectors were most vulnerable due to cost structure and demand volatility. |

---

## 6. Recommendations

### For Businesses
- Avoid over-hiring during funding booms
- Implement workforce elasticity planning
- Monitor burn rate vs. revenue growth continuously

### For Investors
- Evaluate operational efficiency, not just funding size
- Assess workforce scalability risks before investing

### For Analysts
- Track layoffs alongside macroeconomic indicators
- Use rolling time-series models for predictive insights

---

## 7. Conclusion

This analysis highlights that global layoffs are driven by a combination of macroeconomic pressures, corporate over-expansion, and strategic restructuring. While large companies such as Amazon and Google dominate absolute layoff numbers, smaller companies often experience more severe proportional workforce reductions.

Overall, the data reflects a structural correction within the global tech industry rather than isolated company failures.

---

*Analysis conducted using PostgreSQL · Techniques: CTEs, Window Functions, Aggregations, Views, String Functions, Date Truncation, Correlation*
