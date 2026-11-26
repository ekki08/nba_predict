import argparse
import time
from pathlib import Path

from nba_api.stats.endpoints import leaguegamelog
from sqlalchemy import true

RAW_DIR = Path(__file__).resolve().parents[2] / "data" / "raw"

def fetch_player_log(season):
    """One row per player per game, for a whole regular season."""
    for attempt in range(1, 4):
        try:
            log = leaguegamelog.LeagueGameLog(
                season = season,
                season_type_all_star= "Regular Season",
                player_or_team_abbreviation = "P", 
                timeout = 60,
            )
            return log.get_data_frames()[0]
        except Exception as err:
            print(f"Attempt{attempt} failed: {err}")
            time.sleep(5*attempt)
    raise RuntimeError(f"Could not Download {season}")

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--season", nargs = "+", default = ["2025-26"])
    args = parser.parse_args()

    RAW_DIR.mkdir(parents=True, exist_ok=True)
    for season in args.season:
        df = fetch_player_log(season)
        out = RAW_DIR / f"players_{season}.csv"
        df.to_csv(out, index=False)
        print(f"{season}: {len(df):,}rows, {df['PLAYER_ID'].nunique()} players -> {out.name}")
        time.sleep(2)

if __name__ == "__main__":
    main()
    
