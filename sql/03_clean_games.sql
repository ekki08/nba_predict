-- One row per game: home team vs away team, with the prediction target.
-- Run after notebook 02 has loaded raw.team_games.
--
-- To rebuild: TRUNCATE clean.games; then re-run the INSERT below.
-- Never patch this table with UPDATE: the query is the source of truth.

CREATE TABLE clean.games (
    game_id          text PRIMARY KEY,      -- now unique: one row per game
    season           text NOT NULL,         -- '2024-25'
    game_date        date NOT NULL,
    home_team        text NOT NULL,
    away_team        text NOT NULL,
    home_pts         integer NOT NULL,
    away_pts         integer NOT NULL,
    home_win         boolean NOT NULL,      -- the TARGET
    is_neutral_site  boolean NOT NULL DEFAULT false,
    CHECK (home_team <> away_team),
    CHECK (home_pts <> away_pts)            -- NBA games cannot end tied
);

CREATE INDEX IF NOT EXISTS games_date_idx ON clean.games (game_date);

-- Self-join raw.team_games so each team sits beside its opponent, then keep
-- only the pairing where h is the home team.
INSERT INTO clean.games (game_id, season, game_date, home_team, away_team,
                         home_pts, away_pts, home_win, is_neutral_site)
SELECT
    h.game_id,
    -- '22024' -> '2024-25'; the +1 wraps correctly ('21999' -> '1999-00')
    right(h.season_id, 4) || '-' || right((right(h.season_id, 4)::int + 1)::text, 2),
    h.game_date,
    h.team_abbreviation,                                    -- home team
    a.team_abbreviation,                                    -- away team
    h.pts,
    a.pts,
    h.wl = 'W',                                             -- home_win
    -- neutral when NEITHER row says 'vs.', plus the Orlando bubble, where the
    -- NBA still named a nominal home team but nobody had home court
    ((not h.matchup like '%vs.%' and not a.matchup like '%vs.%')
     or h.game_date between '2020-07-30' and '2020-08-14')
FROM raw.team_games h
JOIN raw.team_games a
  ON a.game_id = h.game_id
 AND a.team_id <> h.team_id                                 -- pair with the OPPONENT
-- h is home, OR it is a neutral game (a has no 'vs.' either) and h has the
-- smaller id, which keeps exactly one of the two pairings
WHERE h.matchup like '%vs.%'
   or (a.matchup not like '%vs.%' and h.team_id < a.team_id);

-- Expect 9,519 rows across 8 seasons (1,230 per season; 1,059 and 1,080 in
-- the two COVID-affected seasons).
