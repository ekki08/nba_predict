"""
Stage 1 — Collect: pull one NBA season of games from NBA.com via nba_api.

Usage:
    python src/collect/fetch_games.py --season 2024-25

What you get:
    data/raw/games_2024-25.csv  — one row per TEAM per game.
    Every game appears twice (once for each team). Stage 2 will
    reshape this into one row per game: home team vs away team.
"""

import argparse
import time
from pathlib import Path

import pandas as pd
from nba_api.stats.endpoints import leaguegamefinder

RAW_DIR = Path(__file__).resolve().parents[2] / "data" / "raw"


def fetch_season(season: str, season_type: str = "Regular Season") -> pd.DataFrame:
    """Download every team-game for one season. Retries because NBA.com is often slow."""
    for attempt in range(1, 4):
        try:
            finder = leaguegamefinder.LeagueGameFinder(
                season_nullable=season,
                season_type_nullable=season_type,
                league_id_nullable="00",  # "00" = NBA (excludes WNBA / G League)
                timeout=60,
            )
            return finder.get_data_frames()[0]
        except Exception as err:  # network timeouts are common with stats.nba.com
            print(f"Attempt {attempt} failed: {err}")
            time.sleep(5 * attempt)
    raise RuntimeError(f"Could not download season {season}")


def summarize(df: pd.DataFrame) -> None:
    """Quick look at the raw data — the first thing to do with any new dataset."""
    print(f"\nRows: {len(df):,}  (team-games)")
    print(f"Unique games: {df['GAME_ID'].nunique():,}  (should be about rows / 2)")
    print(f"Teams: {df['TEAM_ABBREVIATION'].nunique()}")
    print(f"Date range: {df['GAME_DATE'].min()} to {df['GAME_DATE'].max()}")
    # MATCHUP looks like 'BOS vs. NYK' (home game) or 'BOS @ NYK' (away game)
    home_share = df["MATCHUP"].str.contains("vs.").mean()
    print(f"Share of rows that are home games: {home_share:.1%}  (should be 50%)")
    home_win_rate = (df.loc[df["MATCHUP"].str.contains("vs."), "WL"] == "W").mean()
    print(f"Home team win rate: {home_win_rate:.1%}  <- our Level 0 baseline")
    print("\nColumns:", ", ".join(df.columns))
    print("\nSample rows:")
    print(df[["GAME_DATE", "MATCHUP", "WL", "PTS", "PLUS_MINUS"]].head(6).to_string(index=False))


def main() -> None:
    parser = argparse.ArgumentParser(description="Download one NBA season of games.")
    parser.add_argument("--season", nargs="+", default=["2025-26"], help="One or more seasons, e.g. 2023-24 2024-25")
    args = parser.parse_args()

    RAW_DIR.mkdir(parents=True, exist_ok=True)
    for season in args.season:
        print(f"\n=== {season} ===")
        df = fetch_season(season)
        out = RAW_DIR / f"games_{season}.csv"
        df.to_csv(out, index=False)
        print(f"Saved {out}")
        summarize(df)
        time.sleep(2)  


if __name__ == "__main__":
    main()
