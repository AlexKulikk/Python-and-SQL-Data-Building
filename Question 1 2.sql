-- Create the table
DROP TABLE IF EXISTS dbo.daily_summary;
CREATE TABLE dbo.daily_summary (
    userID INT,
    Gender NVARCHAR(50),
    DateOfBirth DATE,
    Country TEXT,
    playing_date DATE,
    games_played INT,
    odds FLOAT,
    wagers DECIMAL(18,2),
    winnings DECIMAL(18,2),
    successful_deposits DECIMAL(18,2),
    failed_deposits DECIMAL(18,2),
    successful_withdrawals DECIMAL(18,2),
    failed_withdrawals DECIMAL(18,2),
    start_balance DECIMAL(18,2),
    end_balance DECIMAL(18,2)
);

--Question 1
DROP TABLE IF EXISTS #daily_summary;
WITH successful_withdrawals AS (
SELECT 
        userID,
        date AS withdrawal_date,
        SUM(Amount) as withdrawal_amount
FROM dbo.successful_withdrawals
GROUP BY userID, Date
),
successful_deposits AS (
SELECT
        userID,
        date AS deposit_date,
        SUM(Amount) as deposit_amount
FROM dbo.successful_deposits 
GROUP BY userID, date
),
failed_withdrawals AS (
SELECT 
        userID,
        date AS withdrawal_date,
        SUM(Amount) as withdrawal_amount
FROM dbo.failed_withdrawals
GROUP BY userID, Date
),
failed_deposits AS (
SELECT
        userID,
        date AS deposit_date,
        SUM(Amount) as deposit_amount
FROM dbo.failed_deposits
GROUP BY userID, date
),
--Assuming that a player may have EITHER or BOTH a tournament and cash game I merge them as the primary table
games AS
(
SELECT 
        userID,
        date,
        CashGames AS games,
        Odds,
        Wagers,
        Winnings
FROM dbo.Games
UNION ALL
SELECT 
        userID,
        date,
        tournaments,
        odds,
        wagers,
        winnings
FROM dbo.Tournaments
),
daily_games AS
(
SELECT 
        g.userID,
        g.date AS playing_date,
        SUM(g.games) AS games_played,
        SUM(g.Odds) AS odds,
        SUM(g.Wagers) AS wagers,
        SUM(g.Winnings) AS winnings  
FROM games g
GROUP BY g.userID, g.date
)
SELECT 
        dg.userID,
        d.Gender,
        d.DateOfBirth,
        c.Country,
        dg.playing_date,
        dg.games_played,
--For analytical purposes in future use I am converting all Nulls to 0s on value objects
        ISNULL(dg.odds,0)AS odds,
        ISNULL(dg.wagers, 0) AS wagers,
        ISNULL(dg.winnings, 0) AS winnings,
        ISNULL(dep.deposit_amount, 0) AS successful_deposits,
        ISNULL(fd.deposit_amount, 0) AS failed_deposits,
        ISNULL(w.withdrawal_amount, 0) AS successful_withdrawals,
        ISNULL(fw.withdrawal_amount, 0) AS failed_withdrawals
INTO #daily_summary
FROM daily_games dg
--Left join in case player data is missing
        LEFT JOIN dbo.Demographics d
                    ON d.UserID = dg.UserID
        LEFT JOIN dbo.country_reference c
                    ON d.CountryCode = c.CountryCode
        LEFT JOIN successful_withdrawals w
                    ON w.UserID = dg.UserID
                        AND w.withdrawal_date = dg.playing_date
        LEFT JOIN successful_deposits dep
                    ON dep.UserID = dg.UserID
                        AND dep.deposit_date = dg.playing_date
        LEFT JOIN failed_withdrawals fw
                    ON fw.UserID = dg.UserID
                        AND fw.withdrawal_date = dg.playing_date
        LEFT JOIN failed_deposits fd
                    ON fd.userID = dg.UserID
                        and fd.deposit_date = dg.playing_date
ORDER BY dg.playing_date


INSERT INTO dbo.daily_summary
--Question 2
SELECT
    ds.*,
    ISNULL(
        SUM(
            ISNULL(successful_deposits,0) 
            - ISNULL(successful_withdrawals,0) 
            + ISNULL(winnings,0)
        ) OVER(PARTITION BY userID ORDER BY playing_date ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING)
    , 0) AS start_balance,
    ISNULL(
        SUM(
            ISNULL(successful_deposits,0) 
            - ISNULL(successful_withdrawals,0) 
            + ISNULL(winnings,0)
        ) OVER(PARTITION BY userID ORDER BY playing_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
    , 0) AS end_balance
FROM #daily_summary ds
ORDER BY userID, playing_date;





