CREATE DATABASE classplus_analysis;
USE classplus_analysis;

-- Overall funnel table
CREATE TABLE funnel_overall(
	stage_order  int,
    stage_name   VARCHAR(30),
    educators    int
    );
    
-- Segment comparison table
CREATE TABLE funnel_segments (
    stage_order  INT,
    stage_name   VARCHAR(30),
    segment      VARCHAR(20),
    educators    INT,
    arpu_monthly INT
);

-- Conversion rates table
CREATE TABLE conversion_rates (
    transition   VARCHAR(40),
    segment      VARCHAR(20),
    conv_pct     DECIMAL(5,2)
);

-- Revenue impact table
CREATE TABLE revenue_impact (
    segment       VARCHAR(20),
    paid_count    INT,
    arpu_monthly  INT,
    annual_rev_cr DECIMAL(10,2)
);

-- Overall funnel
INSERT INTO funnel_overall VALUES
(1, 'Aware',     100000),
(2, 'Trial',      10000),
(3, 'Activated',   4000),
(4, 'Paid',         800),
(5, 'Retained',     560),
(6, 'Expanded',     140);

-- Segment funnel
INSERT INTO funnel_segments VALUES
(1,'Aware',     'Solo Tutor', 70000, 4000),
(2,'Trial',     'Solo Tutor',  7000, 4000),
(3,'Activated', 'Solo Tutor',  1750, 4000),
(4,'Paid',      'Solo Tutor',   263, 4000),
(5,'Retained',  'Solo Tutor',   158, 4000),
(6,'Expanded',  'Solo Tutor',    24, 4000),
(1,'Aware',     'Institute',  30000,12000),
(2,'Trial',     'Institute',   3000,12000),
(3,'Activated', 'Institute',   1800,12000),
(4,'Paid',      'Institute',    900,12000),
(5,'Retained',  'Institute',    720,12000),
(6,'Expanded',  'Institute',    216,12000);

-- Conversion rates
INSERT INTO conversion_rates VALUES
('Aware → Trial',      'Solo Tutor', 10.00),
('Trial → Activated',  'Solo Tutor', 25.00),
('Activated → Paid',   'Solo Tutor', 15.00),
('Paid → Retained',    'Solo Tutor', 60.00),
('Retained → Expanded','Solo Tutor', 15.00),
('Aware → Trial',      'Institute',  10.00),
('Trial → Activated',  'Institute',  60.00),
('Activated → Paid',   'Institute',  50.00),
('Paid → Retained',    'Institute',  80.00),
('Retained → Expanded','Institute',  30.00);

-- Revenue impact
INSERT INTO revenue_impact VALUES
('Solo Tutor', 263,  4000,  1.26),
('Institute',  900, 12000, 12.96);

-- Overall funnel drop-off at each stage
SELECT stage_order,
       stage_name,
       educators,
       LAG(educators) OVER (ORDER BY stage_order) AS prev_stage,
       ROUND(
         educators * 100.0 /
	     LAG(educators) OVER (ORDER BY stage_order), 1
	   ) AS conversion_pct,
       LAG(educators) OVER (ORDER BY stage_order) 
          - educators AS drop_off
FROM funnel_overall
ORDER BY stage_order;

-- Solo tutor vs institute conversion comparison
SELECT
    stage_name,
    MAX(CASE WHEN segment='Solo Tutor'
        THEN educators END) AS solo_educators,
    MAX(CASE WHEN segment='Institute'
        THEN educators END) AS institute_educators,
    ROUND(
        MAX(CASE WHEN segment='Institute'
            THEN educators END) * 1.0 /
        MAX(CASE WHEN segment='Solo Tutor'
            THEN educators END), 2
    ) AS institute_vs_solo_ratio
FROM funnel_segments
GROUP BY stage_order, stage_name
ORDER BY stage_order;

-- Biggest leak identification
SELECT
    segment,
    transition,
    conv_pct,
    CASE
        WHEN conv_pct < 20 THEN 'CRITICAL LEAK'
        WHEN conv_pct < 40 THEN 'NEEDS ATTENTION'
        ELSE 'HEALTHY'
    END AS status
FROM conversion_rates
ORDER BY segment, conv_pct;

--  Revenue impact comparison
SELECT
    segment,
    paid_count,
    arpu_monthly,
    annual_rev_cr,
    ROUND(
        annual_rev_cr /
        SUM(annual_rev_cr) OVER () * 100, 1
    ) AS revenue_share_pct
FROM revenue_impact
ORDER BY annual_rev_cr DESC;

-- If we fix the solo tutor leak — impact simulation
-- What happens if solo tutor activation→paid
-- improves from 15% to 30%?
SELECT
    'Current' AS scenario,
    263 AS solo_paid,
    900 AS inst_paid,
    ROUND((263 * 4000 * 12)/10000000, 2)
        AS solo_rev_cr,
    ROUND((900 * 12000 * 12)/10000000, 2)
        AS inst_rev_cr
UNION ALL
SELECT
    'Fixed Solo Conversion' AS scenario,
    526 AS solo_paid,
    900 AS inst_paid,
    ROUND((526 * 4000 * 12)/10000000, 2)
        AS solo_rev_cr,
    ROUND((900 * 12000 * 12)/10000000, 2)
        AS inst_rev_cr;

