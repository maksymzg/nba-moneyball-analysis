# 🏀 NBA Moneyball: Salary Efficiency Analysis (2022-23)

> Quantifying the gap between performance and pay in the NBA - and identifying which contracts are systematically overvalued or underpriced by the league's salary structure.

[![Python](https://img.shields.io/badge/Python-3.13-blue.svg)](https://www.python.org/)
[![SQL](https://img.shields.io/badge/SQL-SQLite-orange.svg)](https://www.sqlite.org/)
[![Pandas](https://img.shields.io/badge/Pandas-2.3-150458.svg)](https://pandas.pydata.org/)

---

## 🎯 Key Findings

1. **Rookie contracts are the league's biggest market inefficiency.** Top 20 best-value players (PER per $M) are *all* aged 20–28 on rookie scale or sophomore deals. The CBA structurally underpays young talent.

2. **Veteran max contracts are the worst ROI.** OVERPAID classification (top 20% salary, bottom 40% performance) is dominated by 32–36 year-olds: Hayward, Lowry, Horford, Love. NBA's max-contract cap rewards past performance, not current.

3. **Performance gap is 19x.** Best value player delivers ~9.6 PER per $M; worst delivers ~0.5. The salary cap creates massive efficiency dispersion that smart GMs can exploit.

**Predictive validation:** Players flagged as "underpaid steals" in 2022-23 — Tyrese Haliburton, Desmond Bane, Walker Kessler — all signed nine-figure extensions in subsequent seasons.

---

## 📊 Visualizations

### Salary vs Performance Classification
![Classification scatter](outputs/figures/01_salary_vs_per_classification.png)

### Top 15 Best Value Players
![Top value players](outputs/figures/02_top_value_players.png)

### Team Salary Efficiency
![Team efficiency](outputs/figures/03_team_efficiency.png)

---

## 🛠 Tech Stack

| Layer            | Tool                                    |
| ---------------- | --------------------------------------- |
| Data processing  | Python 3.13, Pandas 2.3, NumPy          |
| Database         | SQLite via SQLAlchemy 2.0               |
| Analysis         | SQL (CTEs, window functions, aggregates) |
| Visualization    | Matplotlib, Seaborn                     |
| Environment      | Jupyter, VS Code                        |

---

## 📁 Project Structure

```
nba-moneyball-analysis/
├── data/
│   ├── raw/                  # source CSV (gitignored, see Data section)
│   └── processed/            # SQLite database produced by ETL
├── notebooks/
│   ├── 01_eda.ipynb          # exploratory data analysis
│   └── 02_analysis.ipynb     # final analysis with visualizations
├── src/
│   └── etl.py                # ETL pipeline: CSV → cleaned SQLite schema
├── sql/
│   ├── 01_top_value_players.sql
│   ├── 02_overpaid_underpaid.sql
│   ├── 03_team_salary_efficiency.sql
│   └── 04_position_value_ranking.sql
├── outputs/
│   └── figures/              # generated PNG visualizations
├── requirements.txt
└── README.md
```

---

## 🚀 How to Run

```bash
# 1. Clone and enter
git clone https://github.com/<maksymzg>/nba-moneyball-analysis.git
cd nba-moneyball-analysis

# 2. Install dependencies
pip install -r requirements.txt

# 3. Download data (see Data Source section) and place CSV in data/raw/

# 4. Run ETL pipeline (idempotent)
python -m src.etl

# 5. Open notebooks
jupyter notebook notebooks/02_analysis.ipynb
```

---

## 🔬 Methodology

### Data Source
- **Dataset:** [NBA Player Stats & Salaries 2014-2023 (Kaggle)](https://www.kaggle.com/datasets/albarpambagio/nba-player-stats-and-salaries-2014-2023)
- **Scope analyzed:** 2022-23 regular season, 539 unique players after cleaning

### ETL Pipeline (`src/etl.py`)

1. **Filter** to regular season (drops playoff duplicates with different denominators)
2. **Deduplicate** post-trade rows: NBA databases create 3 rows for traded players (Team A, Team B, "2TM" total). The pipeline keeps only the `2TM` aggregate to align with season-long salary
3. **Validate** with assertion: 1 row per unique `player_id`
4. **Split** into normalized schema:
   - `player_stats` — performance dimensions (PER, PPG, shooting splits, etc.)
   - `player_salaries` — compensation + computed value KPIs (`pts_per_million`, `per_per_million`, `total_pts_per_million`)
5. **Load** to SQLite (idempotent via `if_exists='replace'`)

### SQL Analysis Layer (`sql/`)

| Query | Technique | Insight |
| `01_top_value_players.sql` | INNER JOIN, filtering | Top performers per $ spent |
| `02_overpaid_underpaid.sql` | CTE + `NTILE(5)` window function + `CASE` | Quintile-based value classification |
| `03_team_salary_efficiency.sql` | `GROUP BY`, `HAVING`, aggregations | Team-level ROI ranking |
| `04_position_value_ranking.sql` | CTE + `DENSE_RANK() OVER (PARTITION BY)` | Top 3 value picks per position |

### Key Design Decisions

- **Two-table schema instead of single flat table:** demonstrates joins, mirrors how stats and salaries are sourced separately in production
- **KPIs computed in ETL, not SQL:** business definitions live in one place (DRY principle); SQL queries consume the metrics
- **`pathlib.Path` + script-relative paths:** pipeline runs identically regardless of working directory
- **Filter thresholds (50+ games, 20+ MPG):** eliminates two-way contracts and small-sample-size noise that would dominate value rankings

---

## ⚠️ Limitations

- **Single season:** no longitudinal trend analysis — robust value identification would require 3-5 years
- **No win contribution:** PER is a per-100-possessions metric; doesn't capture defense, clutch performance, or team fit
- **Salary != cap hit:** dataset uses adjusted salary; signing bonuses, trade kickers, and dead money are out of scope
- **Survivorship bias in PER:** players who play very few minutes have inflated PER variance

---

## 👤 Author

**Maksym** — Master's student in Economic Data Analytics, Poznań University of Economics

- 🔗 GitHub: [@maksymzg](https://github.com/maksymzg)
- 💼 LinkedIn: [Maksym Wieczorek](https://www.linkedin.com/in/maksym-wieczorek-31589b280/)