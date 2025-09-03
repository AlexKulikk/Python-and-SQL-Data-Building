-- Create the table
DROP TABLE IF EXISTS dbo.monthly_summary;
CREATE TABLE dbo.monthly_summary (
    summary_date DATE,
    unique_players INT,
    games_played INT,
    total_wagers DECIMAL(18,2),
    total_winnings DECIMAL(18,2),
    average_odds DECIMAL(18,2)
);

INSERT INTO dbo.monthly_summary (summary_date, unique_players, games_played, total_wagers, total_winnings, average_odds)
SELECT 
    CAST(DATEFROMPARTS(YEAR(playing_date), MONTH(playing_date), 1) AS DATE) AS summary_date, 
    COUNT(DISTINCT userID) AS unique_players,
    SUM(games_played) AS games_played,
    SUM(wagers) AS total_wagers,
    SUM(winnings) AS total_winnings,
    AVG(odds) AS average_odds
FROM dbo.daily_summary
GROUP BY YEAR(playing_date), MONTH(playing_date)