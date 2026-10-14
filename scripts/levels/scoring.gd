## Scoring utility for Geometry World.
## Provides pure functions for calculating level scores, star ratings,
## time bonuses, and best-score gating logic.
class_name Scoring
extends RefCounted


## Calculates the total score as a weighted percentage (0-100).
## Each of the four components contributes 25% to the final score:
## coins collected, enemies defeated, correct answers, and time bonus.
## Parameters:
##   coins_collected: number of coins the player picked up
##   coins_total: total coins available in the level
##   enemies_defeated: number of enemies the player defeated
##   enemies_total: total enemies present in the level
##   correct_answers: number of questions answered correctly
##   total_questions: total questions presented in the level
##   completion_time: time in seconds the player took to finish the level
##   par_time: target completion time in seconds for the level
## Returns: an integer score between 0 and 100 inclusive
func calculate_total_score(
	coins_collected: int, coins_total: int,
	enemies_defeated: int, enemies_total: int,
	correct_answers: int, total_questions: int,
	completion_time: float, par_time: float
) -> int:
	var coin_pct := safe_percentage(coins_collected, coins_total)
	var enemy_pct := safe_percentage(enemies_defeated, enemies_total)
	var question_pct := safe_percentage(correct_answers, total_questions)
	var time_pct := calculate_time_bonus(completion_time, par_time)

	var total := (coin_pct * 0.25 + enemy_pct * 0.25 + question_pct * 0.25 + time_pct * 0.25)
	return int(clamp(total * 100, 0, 100))


## Calculates the star rating based on total percentage score.
## Thresholds:
##   0-49  → 0 stars
##   50-69 → 1 star
##   70-89 → 2 stars
##   90-100 → 3 stars
## Parameters:
##   score_percentage: integer score from 0 to 100
## Returns: an integer star rating from 0 to 3
func calculate_star_rating(score_percentage: int) -> int:
	if score_percentage >= 90:
		return 3
	elif score_percentage >= 70:
		return 2
	elif score_percentage >= 50:
		return 1
	else:
		return 0


## Calculates the time bonus as a float between 0.0 and 1.0 using piecewise logic.
## If completion_time <= par_time: bonus is 1.0 (full marks).
## If completion_time >= 2 * par_time: bonus is 0.0 (no marks).
## Otherwise: linear interpolation between 1.0 and 0.0.
## Parameters:
##   completion_time: time in seconds the player took to finish the level
##   par_time: target completion time in seconds for the level
## Returns: a float between 0.0 and 1.0
func calculate_time_bonus(completion_time: float, par_time: float) -> float:
	if par_time <= 0.0:
		return 0.0
	if completion_time <= par_time:
		return 1.0
	elif completion_time >= par_time * 2.0:
		return 0.0
	else:
		return 1.0 - (completion_time - par_time) / par_time


## Safely calculates the percentage of collected items out of a total.
## Handles division by zero by returning 0.0 when total is zero or negative.
## Parameters:
##   collected: number of items collected (numerator)
##   total: total items available (denominator)
## Returns: a float between 0.0 and 1.0
func safe_percentage(collected: int, total: int) -> float:
	if total <= 0:
		return 0.0
	return float(collected) / float(total)


## Determines whether a new score should replace the existing best score.
## A new score is saved only if it is strictly greater than the existing best.
## Parameters:
##   new_score: the score from the current level completion (0-100)
##   existing_best: the previously saved best score for the level (0-100)
## Returns: true if new_score should be persisted, false otherwise
func should_save_score(new_score: int, existing_best: int) -> bool:
	return new_score > existing_best
