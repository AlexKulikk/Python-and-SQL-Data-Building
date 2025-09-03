--Folllowing objects are the value methodology for players where each of the rules drives the total value:
--High activity - Number of days played
--High Deposits - Total value of all deposits
--Large wagers 
--Total wagers are higher than total winnings
--Total Deposits are higher than Total Withdrawls
--Average wagers are higher than average winnings

DROP TABLE IF EXISTS #player_value;
WITH player_metrics AS (
    SELECT 
        userID,
        SUM(wagers) AS total_wagers,
        SUM(successful_deposits) AS total_deposits,
        SUM(successful_withdrawals) AS total_withdrawals,
        COUNT(DISTINCT playing_date) AS active_days,
        SUM(wagers)-SUM(winnings) AS total_revenue,
        SUM(successful_deposits)-SUM(successful_withdrawals) AS total_revenue_stream,
        AVG(wagers)-AVG(winnings) AS average_profitability
    FROM dbo.daily_summary
    GROUP BY userID
),
--Because the data set is relatively small there are large differences in value within the same quartile
--However this would be resolved in a live data set
value_segments AS (
    SELECT *,
        NTILE(10) OVER (ORDER BY total_wagers DESC) AS wager_quartile,
        NTILE(10) OVER (ORDER BY total_deposits DESC) AS deposit_quartile,
        NTILE(10) OVER (ORDER BY total_withdrawals ASC) AS withdrawl_quartile,
        NTILE(10) OVER (ORDER BY active_days DESC) AS active_days_quartile,
        NTILE(10) OVER (ORDER BY total_revenue DESC) AS revenue_quartile,
        NTILE(10) OVER (ORDER BY total_revenue_stream DESC) AS revenue_stream_quartile,
        NTILE(10) OVER (ORDER BY average_profitability DESC) AS profitability_quartile
    FROM player_metrics
),
combined_scores AS (
    SELECT *,
        wager_quartile + deposit_quartile + withdrawl_quartile + active_days_quartile
        + revenue_quartile + revenue_stream_quartile + profitability_quartile AS value_score
    FROM value_segments
), 
category_division AS
(
SELECT *,
    NTILE(3) OVER (ORDER BY value_score ASC) AS value_segment
FROM combined_scores
)
SELECT 
        userID,
        CASE   
            WHEN value_segment = '1' THEN 'High Value'
            WHEN value_segment = '2' THEN 'Medium Value'
            ELSE 'Low Value'
        END as 'player_value'
INTO #player_value
FROM category_division
ORDER BY value_segment ASC

--Risk methodology
--High failed deposits - potential fraud risk
--High number of failed deposits
--High wager to winner ratio
--Additionally large swings between start and end day balance could be indicative of fraud behavior

DROP TABLE IF EXISTS #player_risk;
;WITH failed_deposits AS
(
SELECT 
        userid,
        COUNT(*) AS failed_deposit_count
FROM dbo.daily_summary
WHERE failed_deposits > 0
GROUP BY userid
),
risk_factors AS
(
SELECT 
        userid,
        SUM(failed_deposits) AS total_failed_deposits,
        SUM(winnings)-SUM(wagers) AS win_wager_ratio
FROM dbo.daily_summary
GROUP BY userid
),
combined_tables AS
(
SELECT 
        rf.userID,
        rf.total_failed_deposits,
        fd.failed_deposit_count,
        rf.win_wager_ratio
FROM risk_factors rf
        LEFT JOIN failed_deposits fd
                ON rf.userID = fd.userID
),
quartiles AS
(
SELECT  
        userID,
        NTILE(10) OVER(ORDER BY COALESCE(failed_deposit_count,0) DESC) AS failed_deposit_count,    
        NTILE(10) OVER(ORDER BY total_failed_deposits DESC) AS total_failed_deposits,
        NTILE(10) OVER(ORDER BY win_wager_ratio DESC) AS win_wager_ratio    
FROM combined_tables 
),
combined_scores AS (
    SELECT *,
        failed_deposit_count + total_failed_deposits + win_wager_ratio AS value_score
    FROM quartiles
), 
category_division AS
(
SELECT *,
    NTILE(3) OVER (ORDER BY value_score ASC) AS value_segment
FROM combined_scores
)
SELECT 
        userID,
        CASE   
            WHEN value_segment = '1' THEN 'High Risk'
            WHEN value_segment = '2' THEN 'Medium Risk'
            ELSE 'Low Risk'
        END as 'player_risk'
INTO #player_risk
FROM category_division
ORDER BY value_segment ASC


--Player demographics
SELECT 
        pr.userID, 
        cr.Country, 
        d.Gender,
        DATEDIFF(YEAR, DateOfBirth, GETDATE()) 
        - CASE 
            WHEN (MONTH(DateOfBirth) > MONTH(GETDATE())) 
                 OR (MONTH(DateOfBirth) = MONTH(GETDATE()) AND DAY(DateOfBirth) > DAY(GETDATE())) 
            THEN 1 ELSE 0 
        END AS Age,
        pv.player_value, 
        pr.player_risk 
FROM #player_risk pr
    INNER JOIN #player_value pv
            ON pv.userID = pr.userID
    LEFT JOIN dbo.Demographics d
            ON d.UserID = pr.userID
    LEFT JOIN dbo.country_reference cr
            ON cr.CountryCode = d.CountryCode

