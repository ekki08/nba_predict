-- The model-ready view: one row per game with every feature and the target.
--
-- RUN THIS AFTER notebook 03_elo, which creates clean.game_elo. That is the
-- one place where the pipeline depends on Python finishing before SQL runs.

CREATE VIEW clean.model_data AS
SELECT g.game_id,
       g.season,
       g.game_date,
       g.home_team,
       g.away_team,
       g.is_neutral_site,

       f.home_rest,
       f.away_rest,
       f.rest_diff,
       f.home_back_to_back,
       f.away_back_to_back,

       e.elo_home_pre,
       e.elo_away_pre,
       -- the rating gap, which is more useful to a model than the two ratings
       -- separately. The home bonus is deliberately NOT folded in here, so the
       -- model can learn the size of home advantage itself from is_neutral_site.
       e.elo_home_pre - e.elo_away_pre               AS elo_diff,
       e.elo_probs,

       ha.available_minutes                          AS home_avail,
       aa.available_minutes                          AS away_avail,
       ha.available_minutes - aa.available_minutes   AS avail_diff,

       g.home_win                                    -- target last, by convention
FROM clean.games g
JOIN clean.game_features f      ON f.game_id = g.game_id
JOIN clean.game_elo e           ON e.game_id = g.game_id
JOIN clean.team_availability ha ON ha.game_id = g.game_id AND ha.team_abbreviation = g.home_team
JOIN clean.team_availability aa ON aa.game_id = g.game_id AND aa.team_abbreviation = g.away_team;

-- select season, count(*) as total from clean.model_data md where avail_diff isnull group by 1;

-- select * from clean.avg_player_minutes am where player_name = 'LeBron James' order by game_date limit 25;

-- Expect 9,519 rows. 16 have a NULL avail_diff (the opening games of 2018-19,
-- where no player had any history yet); the notebooks drop those before
-- training. All 16 fall in the training seasons, so the test season is intact.
