CREATE OR ALTER PROCEDURE dbo.question_3
  @player_id VARCHAR(100),
  @metric NVARCHAR(50)
AS
BEGIN;

  DECLARE @sql NVARCHAR(MAX) = N'
    WITH s AS (
      SELECT 
             userid,
             playing_date,
             CASE
               WHEN @m = ''wagers'' THEN ISNULL(wagers,0)
               WHEN @m = ''successful_withdrawals'' THEN ISNULL(successful_withdrawals,0)
               WHEN @m = ''failed_withdrawals'' THEN ISNULL(failed_withdrawals,0)
               WHEN @m = ''winnings'' THEN ISNULL(winnings,0)
               WHEN @m = ''successful_deposits'' THEN ISNULL(successful_deposits,0)
               WHEN @m = ''failed_deposits'' THEN ISNULL(failed_deposits,0)
               WHEN @m = ''start_balance'' THEN ISNULL(start_balance,0)
               WHEN @m = ''end_balance'' THEN ISNULL(end_balance,0)
               ELSE 0 END AS amount
      FROM dbo.daily_summary
      WHERE userid = @pid
    ), tot AS (SELECT SUM(amount) AS total_amount FROM s)
    SELECT 
           @pid AS input_user_id, 
           @m AS input_metric,
           s.playing_date,
           s.amount AS [' + @metric + N'],
           CAST(ROUND(CASE WHEN t.total_amount = 0 THEN 0 ELSE 100 * s.amount / t.total_amount END,2) AS DECIMAL(10,2)) AS percent_of_total,
           t.total_amount
    FROM s CROSS JOIN tot t
    ORDER BY s.playing_date';

  EXEC sp_executesql @sql,
                     N'@pid NVARCHAR(50), @m NVARCHAR(50)',
                     @pid = @player_id, @m = @metric;
END
GO