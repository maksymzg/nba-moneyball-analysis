-- =============================================================================
-- 02_overpaid_underpaid.sql
-- Cel: Klasyfikacja graczy na quintile pod kątem salary vs performance.
--      Identyfikacja "overpaid" (top 20% salary, bottom 40% performance)
--      i "underpaid" (bottom 40% salary, top 20% performance).
-- Techniki:
--   - CTE (Common Table Expressions) - czytelność wieloetapowych transformacji
--   - Window function NTILE() - podział populacji na percentyle
--   - CASE WHEN - klasyfikacja kategoryczna
-- =============================================================================

WITH player_metrics AS (
    -- Krok 1: JOIN tabel + filtr biznesowy
    SELECT
        s.player_id,
        s.player_name,
        s.team,
        s.position,
        s.age,
        s.games,
        s.points_per_game,
        s.per,
        sal.salary_usd
    FROM player_stats AS s
    INNER JOIN player_salaries AS sal
        ON s.player_id = sal.player_id
    WHERE s.games >= 50
      AND s.minutes_per_game >= 20
),
ranked AS (
    -- Krok 2: Window functions - kwintyle salary i performance
    -- NTILE(5) dzieli populację na 5 grup po ~równej liczbie graczy
    -- Tile 1 = bottom 20%, Tile 5 = top 20%
    SELECT
        player_id,
        player_name,
        team,
        position,
        age,
        games,
        points_per_game,
        per,
        salary_usd,
        NTILE(5) OVER (ORDER BY salary_usd ASC) AS salary_quintile,
        NTILE(5) OVER (ORDER BY per ASC)        AS performance_quintile
    FROM player_metrics
)
-- Krok 3: Klasyfikacja biznesowa
SELECT
    player_name,
    team,
    position,
    age,
    points_per_game,
    per,
    salary_usd,
    salary_quintile,
    performance_quintile,
    CASE
        WHEN salary_quintile = 5 AND performance_quintile <= 2 THEN 'OVERPAID'
        WHEN salary_quintile <= 2 AND performance_quintile = 5 THEN 'UNDERPAID (steal)'
        WHEN salary_quintile = performance_quintile             THEN 'FAIR VALUE'
        WHEN salary_quintile > performance_quintile             THEN 'slightly overpaid'
        ELSE                                                         'slightly underpaid'
    END AS value_classification
FROM ranked
ORDER BY
    -- Pokażmy najpierw skrajne przypadki: overpaid i underpaid
    CASE
        WHEN salary_quintile = 5 AND performance_quintile <= 2 THEN 1
        WHEN salary_quintile <= 2 AND performance_quintile = 5 THEN 2
        ELSE 3
    END,
    salary_usd DESC;