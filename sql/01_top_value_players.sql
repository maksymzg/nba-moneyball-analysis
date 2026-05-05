-- =============================================================================
-- 01_top_value_players.sql
-- Cel: Top 20 graczy NBA z najlepszym stosunkiem performance/salary
-- Technika: INNER JOIN, WHERE filter, ORDER BY
-- =============================================================================
-- Filtr biznesowy: minimum 50 gier (~60% sezonu) i 20 minut/mecz - eliminujemy
-- "small sample size" graczy z rookie contracts, którzy zagrali 5 meczów.
-- Bez tego top byłby zdominowany przez dwukierunkowe kontrakty G-League.

SELECT
    s.player_name,
    s.team,
    s.position,
    s.age,
    s.games,
    s.points_per_game,
    s.per,
    sal.salary_usd,
    ROUND(sal.per_per_million, 2)        AS per_per_million,
    ROUND(sal.total_pts_per_million, 1)  AS total_pts_per_million
FROM player_stats AS s
INNER JOIN player_salaries AS sal
    ON s.player_id = sal.player_id
WHERE s.games >= 50
  AND s.minutes_per_game >= 20
ORDER BY sal.per_per_million DESC
LIMIT 20;
