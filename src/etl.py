"""
ETL: NBA Player Stats & Salaries 2022-23 → SQLite

Wczytuje surowy CSV z Kaggle, czyści duplikaty po trade'ach,
rozbija na schemat relacyjny (stats + salaries) i ładuje do SQLite.

Usage:
    python -m src.etl
"""

from pathlib import Path
import pandas as pd
from sqlalchemy import create_engine

# Ścieżki - liczone względem katalogu głównego projektu
PROJECT_ROOT = Path(__file__).resolve().parent.parent
RAW_CSV = PROJECT_ROOT / "data" / "raw" / "cleaned_pergame_and_advance_2023_w_salaries.csv"
DB_PATH = PROJECT_ROOT / "data" / "processed" / "nba.db"


def load_raw(csv_path: Path) -> pd.DataFrame:
    """Wczytuje surowy CSV."""
    df = pd.read_csv(csv_path)
    print(f"[load_raw] Wczytano {len(df)} wierszy, {len(df.columns)} kolumn")
    return df


def clean_data(df: pd.DataFrame) -> pd.DataFrame:
    """
    Czyszczenie danych:
    1. Filtr Regular Season (drop playoffs - inne dane, inny scope)
    2. Deduplikacja graczy po trade'ach: zostaw 2TM/3TM gdy istnieje, inaczej oryginał
    3. Walidacja: 1 wiersz per gracz
    """
    # Tylko regular season
    df = df[df['Season Type'] == 'Regular'].copy()

    # Identyfikuj graczy z multi-team rows (2TM, 3TM, 4TM)
    multi_team_players = df[df['Team'].str.contains('TM', na=False)]['Player-additional'].unique()

    # Zostaw: gracze bez trade'a (cały rekord) LUB wiersze z 'TM' dla trade'owanych
    mask = (~df['Player-additional'].isin(multi_team_players)) | \
           (df['Team'].str.contains('TM', na=False))
    df = df[mask].copy()

    # Walidacja
    assert df['Player-additional'].nunique() == len(df), \
        "Każdy gracz musi mieć dokładnie 1 wiersz"

    print(f"[clean_data] Po czyszczeniu: {len(df)} graczy")
    return df


def build_stats_table(df: pd.DataFrame) -> pd.DataFrame:
    """
    Tabela performance: kluczowe stats per gracz.
    Wymiar: PERFORMANCE.
    """
    cols = [
        'Player-additional', 'Player', 'Age', 'Team', 'Pos',
        'G', 'GS', 'MP', 'PTS', 'TRB', 'AST', 'STL', 'BLK', 'TOV',
        'FG%', '3P%', 'FT%', 'eFG%', 'PER'
    ]
    stats = df[cols].copy()
    stats = stats.rename(columns={
        'Player-additional': 'player_id',
        'Player': 'player_name',
        'Age': 'age',
        'Team': 'team',
        'Pos': 'position',
        'G': 'games',
        'GS': 'games_started',
        'MP': 'minutes_per_game',
        'PTS': 'points_per_game',
        'TRB': 'rebounds_per_game',
        'AST': 'assists_per_game',
        'STL': 'steals_per_game',
        'BLK': 'blocks_per_game',
        'TOV': 'turnovers_per_game',
        'FG%': 'fg_pct',
        '3P%': 'three_pct',
        'FT%': 'ft_pct',
        'eFG%': 'efg_pct',
        'PER': 'per',
    })
    return stats


def build_salaries_table(df: pd.DataFrame) -> pd.DataFrame:
    """
    Tabela płac: salary + value metrics (KPI).
    Wymiar: COMPENSATION.
    """
    sal = df[['Player-additional', 'Player', 'Adjusted Salary', 'PTS', 'PER', 'G']].copy()
    sal = sal.rename(columns={
        'Player-additional': 'player_id',
        'Player': 'player_name',
        'Adjusted Salary': 'salary_usd',
    })

    # KPI: value-for-money metrics
    salary_in_millions = sal['salary_usd'] / 1_000_000
    sal['pts_per_million'] = sal['PTS'] / salary_in_millions
    sal['per_per_million'] = sal['PER'] / salary_in_millions
    sal['total_points_season'] = sal['PTS'] * sal['G']  # PTS to per-game, mnożymy przez liczbę gier
    sal['total_pts_per_million'] = sal['total_points_season'] / salary_in_millions

    # Drop pomocniczych kolumn użytych do obliczeń
    sal = sal.drop(columns=['PTS', 'PER', 'G', 'total_points_season'])

    return sal


def load_to_sqlite(stats: pd.DataFrame, salaries: pd.DataFrame, db_path: Path) -> None:
    """Ładuje obie tabele do SQLite. Drop&recreate dla idempotentności."""
    db_path.parent.mkdir(parents=True, exist_ok=True)
    engine = create_engine(f"sqlite:///{db_path}")

    stats.to_sql('player_stats', engine, if_exists='replace', index=False)
    salaries.to_sql('player_salaries', engine, if_exists='replace', index=False)

    print(f"[load_to_sqlite] Zapisano do {db_path}")
    print(f"  - player_stats: {len(stats)} wierszy")
    print(f"  - player_salaries: {len(salaries)} wierszy")


def main():
    print("=== NBA ETL Pipeline ===\n")
    raw = load_raw(RAW_CSV)
    cleaned = clean_data(raw)
    stats = build_stats_table(cleaned)
    salaries = build_salaries_table(cleaned)
    load_to_sqlite(stats, salaries, DB_PATH)
    print("\n✓ ETL zakończony pomyślnie")


if __name__ == "__main__":
    main()