-- =============================================================================
-- 03_team_salary_efficiency.sql
-- Cel: Ranking klubów NBA pod kątem efektywności wydanych pieniędzy.
--      Który klub dostał najwięcej PER per zainwestowanego $?
-- Techniki:
--   - GROUP BY - agregacja na poziomie zespołu
--   - SUM, AVG, COUNT - klasyczne funkcje agregujące
--   - HAVING - filtrowanie PO agregacji (vs WHERE - PRZED)
--   - ROUND - prezentacja
-- =============================================================================
-- Uwaga: filtrujemy '2TM' bo to fikcyjny "team" graczy z trade'ami w sezonie.
-- Trzymamy go w danych dla integralności salary, ale w analizie team-level
-- nie ma sensu.

SELECT
    s.team,
    COUNT(*)                          AS num_players,
    ROUND(AVG(s.per), 2)              AS avg_per,
    ROUND(SUM(sal.salary_usd) / 1e6, 1) AS total_payroll_millions,
    ROUND(AVG(sal.salary_usd) / 1e6, 2) AS avg_salary_millions,
    -- KPI: ile sumarycznego PER kupił klub za każdy milion dolarów
    ROUND(SUM(s.per) / (SUM(sal.salary_usd) / 1e6), 2) AS per_per_million_team
FROM player_stats AS s
INNER JOIN player_salaries AS sal
    ON s.player_id = sal.player_id
WHERE s.team != '2TM'
  AND s.games >= 20  -- minimalny wkład w sezon
GROUP BY s.team
HAVING COUNT(*) >= 8  -- tylko zespoły z reprezentatywną liczbą graczy
ORDER BY per_per_million_team DESC;