-- =============================================================================
-- 04_position_value_ranking.sql
-- Cel: Top 3 best value players w każdej pozycji (PG, SG, SF, PF, C).
--      Pokazuje który GM mógłby najtaniej wzmocnić konkretną pozycję.
-- Techniki:
--   - RANK() OVER (PARTITION BY) - ranking w obrębie grupy
--   - CTE filtrujący wyniki window function (musi być, bo WHERE nie działa
--     bezpośrednio na window - klasyczna pułapka SQL)
-- =============================================================================

WITH player_value AS (
    SELECT
        s.player_name,
        s.position,
        s.team,
        s.age,
        s.games,
        s.points_per_game,
        s.per,
        sal.salary_usd,
        sal.per_per_million,
        -- Rankuj graczy WEWNĄTRZ każdej pozycji wg per_per_million
        -- DENSE_RANK użyte zamiast RANK żeby uniknąć skoków przy remisach
        DENSE_RANK() OVER (
            PARTITION BY s.position
            ORDER BY sal.per_per_million DESC
        ) AS value_rank_in_position
    FROM player_stats AS s
    INNER JOIN player_salaries AS sal
        ON s.player_id = sal.player_id
    WHERE s.games >= 50
      AND s.minutes_per_game >= 20
      AND s.position IN ('PG', 'SG', 'SF', 'PF', 'C')  -- czyste pozycje
)
SELECT
    position,
    value_rank_in_position AS rank_in_pos,
    player_name,
    team,
    age,
    points_per_game,
    per,
    ROUND(salary_usd / 1e6, 2)        AS salary_millions,
    ROUND(per_per_million, 2)         AS per_per_M
FROM player_value
WHERE value_rank_in_position <= 3
ORDER BY position, value_rank_in_position;