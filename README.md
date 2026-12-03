# NBA Win Prediction
 
Predicts the probability that the home team wins an NBA game, using only information
available before tip-off: team strength, rest, home court, and player availability.
 
Eight seasons (2018-19 to 2025-26), 9,519 games, trained and tested with a strict
time-based split.
 
## Results
 
Trained on 2018-19 through 2023-24, validated on 2024-25 (used only for XGBoost early
stopping), and tested once on 2025-26 (1,230 games).
 
| Model | Brier | Accuracy | Notes |
| --- | --- | --- | --- |
| Always pick home (baseline) | 0.247 | 0.550 | the bar every model must clear |
| Elo ratings | 0.2092 | **0.6813** | team strength only |
| **Logistic regression** | **0.2066** | 0.6715 | **chosen model** |
| XGBoost | 0.2075 | 0.6780 | tied; not worth the complexity |
 
**16% reduction in Brier score** over the baseline.
 
The project predicts probabilities, not winners, so Brier score is the primary metric
and was chosen before any model was run. Elo picks winners marginally better; logistic
regression produces better probabilities.
 
### Calibration
 
![Calibration on the 2025-26 test season](docs/calibration.png)
 
When the model says 70%, the home team wins about 70% of the time. Predictions were
sorted into ten equal-sized bins on the test season:
 
| Predicted | Actual |
| --- | --- |
| 0.228 | 0.171 |
| 0.341 | 0.333 |
| 0.421 | 0.390 |
| 0.482 | 0.496 |
| 0.537 | 0.537 |
| 0.592 | 0.610 |
| 0.652 | 0.699 |
| 0.707 | 0.618 |
| 0.763 | 0.846 |
| 0.850 | 0.846 |
 
With 123 games per bin the standard error is about 0.045, so individual bins can sit
0.09 off the diagonal on noise alone. The two largest gaps are adjacent and opposite in
sign, which is what noise looks like rather than systematic bias.
 
Predictions span 0.23 to 0.85 across bins. The baseline said 0.556 for every game, so
the model is both calibrated and informative, not merely calibrated.
 
## Key findings
 
**Player availability is what beat Elo.** Rest days alone, added to Elo, produced no
measurable improvement (Brier 0.2095 vs Elo's 0.2092). Adding availability moved it to
0.2066.
 
**Availability is not a proxy for team strength.** Elo's coefficient stayed at 0.0056
when availability was added. If the two features were measuring the same thing, Elo's
weight would have shrunk.
 
**Home advantage has declined.** Solving the Elo formula against the observed 55.6% home
win rate gives a home bonus of 39 rating points; the fitted logistic model implies about
44. Public NBA Elo models have historically used 100.
 
**Fatigue roughly cancels home court.** When the home team is on a back-to-back and the
away team is not, the home win rate falls to 0.483. When the reverse is true, it rises
to 0.607.
 
**Missing players hurt more than surplus availability helps.** Win rate climbs steeply
as available minutes rise toward 240 (0.358 to 0.508) and then flattens (0.508 to
0.531). A team cannot play more than 240 minutes, so beyond a healthy rotation there is
little left to gain.
 
**The complex model did not win.** XGBoost found the non-linear availability curve
(visible in its SHAP values) but tied with logistic regression on the test season. The
simpler model was chosen: every coefficient reads as an odds ratio, it retrains
instantly, and it has no hyperparameters to maintain.

Feature importance (mean absolute SHAP, XGBoost):

![Feature impact across the test season, XGBoost SHAP values](docs/shap_summary.png)

Each dot is one game. Its horizontal position is how much that feature pushed that
particular prediction, and its colour is whether the feature value was high or low.
`avail_diff` stretches further left than right: missing players hurt more than surplus
availability helps, the same asymmetry the raw win rates show.

| Feature | Impact |
| --- | --- |
| `elo_diff` | 0.663 |
| `avail_diff` | 0.122 |
| `rest_diff` | 0.064 |
| `home_court` | 0.000 |
 
`home_court` scores zero because 99% of games are home games, so there is too little
variation for a tree to split on. The home advantage is absorbed into the model's base
rate instead of appearing as a feature.
 
## How it works
 
### Features
 
All features are built from games played **before** the game being predicted.
 
| Feature | Definition |
| --- | --- |
| `elo_diff` | Home Elo minus away Elo, both taken before tip-off |
| `rest_diff` | Days since each team's previous game, capped at 7, home minus away |
| `avail_diff` | Available minutes, home minus away |
| `home_court` | 1 for a real home game, 0 at a neutral site |
 
**Elo** starts every team at 1500, updates after each game with K = 20 and a home bonus
of 39 rating points (0 at neutral sites), and reverts 25% toward 1500 between seasons.
Each game's prediction is recorded *before* the result updates the ratings.
 
**Available minutes** sums, over every player who appeared in a game, that player's
average minutes across his previous 20 games with that team. A healthy rotation totals
near 240 (a team's total minutes in a game); a depleted one is well below. A player who
is out simply has no row, so he contributes nothing.
 
### Preventing leakage
 
Every feature answers the question "would this have been known before tip-off?"
 
- Rolling averages use `ROWS BETWEEN n PRECEDING AND 1 PRECEDING`, never `CURRENT ROW`.
- Elo records its prediction before applying the result.
- The data is split by time, never randomly.
 
## Setup
 
```bash
python -m venv .venv
# Windows: .venv\Scripts\activate    macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
 
cp .env.example .env     # then fill in your PostgreSQL credentials
createdb nba
```
 
## Run order
 
The pipeline alternates between SQL and Python, and the order matters:
`sql/07_model_data.sql` joins a table that notebook 03 creates.
 
| Step | Command | Produces |
| --- | --- | --- |
| 1 | `python src/collect/fetch_games.py --season 2018-19 ... 2025-26` | `data/raw/games_*.csv` |
| 2 | `python src/collect/fetch_players.py --season 2018-19 ... 2025-26` | `data/raw/players_*.csv` |
| 3 | `psql -d nba -f sql/01_schemas.sql -f sql/02_raw_tables.sql` | empty raw tables |
| 4 | `notebooks/02_load_raw.ipynb` | `raw.team_games`, `raw.player_games` |
| 5 | `psql -d nba -f sql/03_clean_games.sql ... -f sql/06_team_availability.sql` | clean tables and views |
| 6 | `notebooks/03_elo_loops.ipynb` | `clean.game_elo` |
| 7 | `psql -d nba -f sql/07_model_data.sql` | `clean.model_data` |
| 8 | `notebooks/04_reg_log.ipynb`, `notebooks/05_model_test.ipynb` | models and results |
 
## Structure
 
```
.
├── sql/                       schema and feature views, numbered in run order
├── src/
│   ├── db.py                  PostgreSQL connection from .env
│   ├── evaluate.py            model comparison and calibration scoring
│   └── collect/
│       ├── fetch_games.py     team game logs from NBA.com
│       └── fetch_players.py   player game logs from NBA.com
├── notebooks/
│   ├── 01a_explore_games.ipynb    profile the raw team data
│   ├── 01b_explore_players.ipynb  profile the raw player data
│   ├── 02_load_raw.ipynb          CSVs into PostgreSQL
│   ├── 03_elo_loops.ipynb         Elo ratings
│   ├── 04_reg_log.ipynb           logistic regression
│   └── 05_model_test.ipynb        XGBoost, Random Forest, comparison
├── docs/                      figures used in this README
└── data/                      raw CSVs (gitignored)
```
 
### Database layers
 
| Layer | Contents |
| --- | --- |
| `raw` | Exactly what NBA.com returned, unmodified |
| `clean` | One row per game, derived features, model-ready view |
 
The clean layer is always rebuilt from raw with `TRUNCATE` plus one `INSERT ... SELECT`,
so the query stays the single source of truth.
 
## Known limitations
 
**Late scratches.** Availability uses who actually played as a stand-in for who was known
to be available before tip-off. Most absences are announced in injury reports beforehand,
but players ruled out shortly before a game are a small source of leakage.
 
**Stale averages after long injuries.** The rolling window counts games, not days, so a
player returning from a season-ending injury carries an average built from games played
long ago.
 
**Neutral-site games before 2024-25.** NBA.com labels international games (Mexico City,
Paris, London) with a nominal home team, so they are not flagged as neutral. This affects
roughly 2-3 games per season. Orlando bubble games from 2019-20 are flagged explicitly by
date.
 
**Home bonus fitted on all seasons.** The Elo home bonus of 39 was derived from the home
win rate across all eight seasons, including the test season. The effect is small, but a
stricter version would derive it from training seasons only.
 
## Data
 
[NBA.com Stats](https://www.nba.com/stats) via the
[`nba_api`](https://github.com/swar/nba_api) package. No API key required.
 
## Stack
 
Python (pandas, scikit-learn, XGBoost, SHAP), PostgreSQL, Jupyter.