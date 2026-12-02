-- Rest days. Computed per team (raw.team_games has one row per team per game,
-- so home and away games share a single timeline), then attached to each game
-- twice: once for the home side, once for the away side.

CREATE VIEW clean.team_rest AS
WITH prev_games AS (
    SELECT game_id,
           team_id,
           team_abbreviation,
           game_date,
           lag(game_date) OVER (PARTITION BY team_id ORDER BY game_date)
               AS prev_game_date
    FROM raw.team_games
),
rest AS (
    SELECT prev_games.*,
           (game_date - prev_game_date) AS rest_days
    FROM prev_games
)
SELECT game_id,
       team_id,
       team_abbreviation,
       game_date,
       rest_days,
       -- NULL (first game in the data) counts as fully rested; cap at 7 so a
       -- 170-day summer break is not treated as 24x better than a week off
       least(coalesce(rest_days, 7), 7) AS rest_days_capped,
       -- coalesce, because (NULL = 1) is NULL, not false
       coalesce(rest_days = 1, false)   AS is_back_to_back
FROM rest;


-- One row per game with both teams' rest side by side.
CREATE VIEW clean.game_features AS
SELECT g.game_id,
       g.game_date,
       g.home_team,
       g.away_team,
       g.home_win,
       hr.rest_days_capped                       AS home_rest,
       ar.rest_days_capped                       AS away_rest,
       hr.rest_days_capped - ar.rest_days_capped AS rest_diff,
       hr.is_back_to_back                        AS home_back_to_back,
       ar.is_back_to_back                        AS away_back_to_back
FROM clean.games g
JOIN clean.team_rest hr ON hr.game_id = g.game_id AND hr.team_abbreviation = g.home_team
JOIN clean.team_rest ar ON ar.game_id = g.game_id AND ar.team_abbreviation = g.away_team;

-- Finding: when only the home team is on a back-to-back the home win rate is
-- 0.483; when only the away team is, it is 0.607. Fatigue roughly cancels out
-- home court.
