-- Availability, measured from who DID play rather than who is missing.
--
-- Add up the usual minutes of everyone who appeared tonight. A healthy
-- rotation totals near 240 (a team's total minutes in a game). If a 36-minute
-- starter is out and an 8-minute reserve takes his place, the total falls.
-- Lower available_minutes = more of the usual rotation missing.

CREATE VIEW clean.team_availability AS
SELECT game_id,
       team_id,
       team_abbreviation,
       round(sum(avg_min_before), 1) AS available_minutes,
       count(*)                      AS players_played,
       -- sum() ignores NULLs, so a debutant contributes 0. The gap between
       -- these two counts shows how often that happens.
       count(avg_min_before)         AS players_with_history
FROM clean.avg_player_minutes
GROUP BY 1, 2, 3;

-- Finding, across 19,038 team-games: win rate climbs steeply from 0.358
-- (45-180 available minutes) to 0.508 (220-240), then flattens to 0.531
-- (280+). Missing players hurt far more than surplus availability helps,
-- because a team cannot play more than 240 minutes.