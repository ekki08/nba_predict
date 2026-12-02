-- Each player's usual minutes, as known BEFORE each game.
--
-- The leakage rule lives in the frame: "1 PRECEDING" stops the window at the
-- game before this one, so tonight's minutes never enter tonight's average.
-- Using CURRENT ROW here would let the feature see the game it is predicting.

CREATE VIEW clean.avg_player_minutes AS
SELECT game_id,
       game_date,
       player_id,
       player_name,
       team_id,
       team_abbreviation,
       min,
       avg(min) OVER w AS avg_min_before,   -- NULL for a player's first game
       count(*) OVER w AS games_before      -- how much history the average rests on
FROM raw.player_games
WINDOW w AS (
    -- partition by player AND team, so a traded player starts fresh with his
    -- new club rather than carrying his old role across
    PARTITION BY player_id, team_id
    ORDER BY game_date
    ROWS BETWEEN 20 PRECEDING AND 1 PRECEDING
);

-- Note: the window counts GAMES PLAYED, not calendar days. A player who missed
-- ten games keeps his healthy average rather than being dragged toward zero,
-- which is what "usual minutes" should mean. The trade-off is that a player
-- returning from a long injury carries a stale average (see README).