-- Raw landing tables. Types are chosen by hand rather than letting pandas
-- guess them, because two of these choices matter:
--   game_id is text, so leading zeros in '0022400061' survive
--   percentage columns allow NULL: a player with 0 attempts has no percentage

-- One row per TEAM per game. Each game appears twice.
CREATE TABLE raw.team_games (
    season_id          text,            -- '22024' = 2 (regular season) + 2024
    team_id            bigint,
    team_abbreviation  text,
    team_name          text,
    game_id            text,
    game_date          date,
    matchup            text,            -- 'BOS vs. NYK' (home) or 'BOS @ NYK' (away)
    wl                 text,
    min                integer,         -- 240 = 48 min x 5 players, more in overtime
    pts                integer,
    fgm                integer,
    fga                integer,
    fg_pct             numeric(4,3),
    fg3m               integer,
    fg3a               integer,
    fg3_pct            numeric(4,3),
    ftm                integer,
    fta                integer,
    ft_pct             numeric(4,3),
    oreb               integer,
    dreb               integer,
    reb                integer,
    ast                integer,
    stl                integer,
    blk                integer,
    tov                integer,
    pf                 integer,
    plus_minus         numeric,         -- arrives as 11.0, so not integer
    loaded_at          timestamptz DEFAULT now(),
    PRIMARY KEY (game_id, team_id)      -- a team plays a game at most once
);

-- One row per PLAYER per game played. A player who did not play has no row,
-- which is how the availability feature detects absences.
CREATE TABLE raw.player_games (
    season_id          text,
    player_id          bigint,
    player_name        text,
    team_id            bigint,
    team_abbreviation  text,
    team_name          text,
    game_id            text,
    game_date          date,
    matchup            text,
    wl                 text,
    min                numeric,
    fgm                integer,
    fga                integer,
    fg_pct             numeric(4,3),
    fg3m               integer,
    fg3a               integer,
    fg3_pct            numeric(4,3),
    ftm                integer,
    fta                integer,
    ft_pct             numeric(4,3),
    oreb               integer,
    dreb               integer,
    reb                integer,
    ast                integer,
    stl                integer,
    blk                integer,
    tov                integer,
    pf                 integer,
    pts                integer,
    plus_minus         numeric,
    fantasy_pts        numeric,
    video_available    integer,
    loaded_at          timestamptz DEFAULT now(),
    PRIMARY KEY (game_id, player_id)
);
