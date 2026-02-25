SELECT * FROM data_dash.elections_data;

/* DESCRIPTION OF THE GIVEN COLUMNS
year = year of winning the constituency
month = which month candidate won
state_name = name of state which has that constituency
state_code = code of the state
assembly_no = which assembly the constituency comes under
ac_type = category for whom the seat is for
candidate_name = name of the candidate
sex = gender of the candidate
age = age of the candidate
candidate_type = category to which candidate belongs
party = party to which candidate belongs
position = position acquired by the candidate after voting
ac_total_candidates = total candidates volunteered for being a leader for the given constituency
total_electors = voters present in that constituency who are eligible to vote
total_votes = votes actually counted towards voting
total_valid_votes = total votes of that constituency (always less than or equal to total_electors)
vote_share_percentage = total_votes * 100 / total_valid_votes
margin = winning margin
margin_percentage = winning margin * 100 / total_votes
turnout_percentage = total_valid_votes * 100 / total_electors
poll_no = 
delimit_id = 
*/

/*
	1. Which constituencies exhibit persistently low, declining, or highly volatile voter
	participation across election cycles?
*/

SELECT 
state_name, ac_name AS constituency,
COUNT(DISTINCT year) AS tenure,
ROUND(AVG(turnout_percentage), 2) AS AVG_turnout,
ROUND(STDDEV(turnout_percentage), 2) AS DEVIATED_turnout
FROM elections_data
WHERE position = 1
GROUP BY state_name, ac_name
ORDER BY DEVIATED_turnout;

/*
	2. How does voter turnout vary with electorate size, number of contesting
	candidates, and electoral competitiveness (margin of victory)?
*/

SELECT
	CASE
    WHEN total_electors < 10000 THEN 'Small Electorate'
    WHEN total_electors BETWEEN 10000 AND 20000 THEN 'Medium Electorate'
    ELSE 'Large Electorate'
END AS electorate_size,
ROUND(AVG(turnout_percentage), 2) AS AVG_turnout,
ROUND(STDDEV(turnout_percentage), 2) AS DEVIATED_turnout,
ROUND(AVG(ac_total_candidates), 1) AS AVG_candidates,
ROUND(AVG(margin_percentage), 2) AS AVG_margin
FROM elections_data
WHERE position = 1
GROUP BY electorate_size
ORDER BY electorate_size DESC;

/*
	3. Which constituencies achieve relatively high participation despite large
	electorates, and what distinguishes them statistically?
*/

WITH NationalAverages AS (
	SELECT
	AVG(total_electors) AS avg_national_electors,
    AVG(turnout_percentage) AS avg_turnout
    FROM elections_data
    WHERE position = 1
)
SELECT
e.state_name,
e.assembly_no,
e.ac_name,
e.candidate_name,
e.turnout_percentage,
e.margin_percentage
FROM elections_data e
CROSS JOIN NationalAverages n
WHERE e.position = 1
AND e.turnout_percentage > n.avg_turnout
ORDER BY e.turnout_percentage;

/*
	4. Which constituencies should be prioritised for targeted participation interventions in the next election cycle? 
	Based on historical data, which constituencies are statistically at risk of declining participation in future elections?
*/

WITH TurnoutHistory AS (
    SELECT 
        state_name,
        ac_name,
        year,
        turnout_percentage,
        LAG(turnout_percentage) OVER (PARTITION BY state_name, ac_name ORDER BY year) as prev_turnout
    FROM elections_data
    WHERE position = 1
),
TurnoutChange AS (
    SELECT 
        state_name,
        ac_name,
        year,
        turnout_percentage,
        prev_turnout,
        (turnout_percentage - prev_turnout) as turnout_diff
    FROM TurnoutHistory
    WHERE prev_turnout IS NOT NULL
)
SELECT 
    state_name,
    ac_name,
    COUNT(*) as elections_with_decline,
    MIN(turnout_diff) as worst_single_drop
FROM TurnoutChange
WHERE turnout_diff < 0
GROUP BY state_name, ac_name
HAVING elections_with_decline >= 2
ORDER BY worst_single_drop ASC;