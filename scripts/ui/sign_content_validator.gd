## Sign Content Validator: Utility for validating educational sign content.
## Provides pure functions for checking word count limits on sign text.
class_name SignContentValidator
extends RefCounted


## Maximum allowed word count for educational sign content.
const MAX_WORD_COUNT: int = 60


## Counts the number of words in a content string by splitting on whitespace.
## Empty or whitespace-only strings return 0 words.
## Parameters:
##   content: the text content to count words in
## Returns: the number of words (non-empty tokens after whitespace split)
func count_words(content: String) -> int:
	var stripped := content.strip_edges()
	if stripped.is_empty():
		return 0
	var words := stripped.split(" ", false)
	return words.size()


## Checks whether the content string is within the allowed word limit (≤60 words).
## Parameters:
##   content: the text content to validate
## Returns: true if word count is less than or equal to MAX_WORD_COUNT
func is_within_word_limit(content: String) -> bool:
	return count_words(content) <= MAX_WORD_COUNT
