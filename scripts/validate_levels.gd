extends SceneTree

const LEVELS_PATH := "res://data/levels/levels.json"
const DICTIONARY_PATH := "res://data/dictionary/bonus_words.json"

func _initialize() -> void:
	var levels_data = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_PATH))
	var dictionary_data = JSON.parse_string(FileAccess.get_file_as_string(DICTIONARY_PATH))
	if not (levels_data is Dictionary) or not (dictionary_data is Dictionary):
		push_error("Level or dictionary JSON could not be parsed.")
		quit(1)
		return
	var dictionary := {}
	for value in dictionary_data.get("words", []):
		dictionary[_normalize(str(value))] = true
	var errors: Array[String] = []
	var checked_answers := 0
	var levels: Array = levels_data.get("levels", [])
	if levels.size() != 1000:
		errors.append("Expected exactly 1000 stages, found %d." % levels.size())
	var expected_id := 1
	var known_racks := {}
	for level_value in levels:
		var level: Dictionary = level_value
		var level_id := int(level.get("id", 0))
		if level_id != expected_id:
			errors.append("Expected stage ID %d, found %d." % [expected_id, level_id])
		expected_id += 1
		var letters: Array = level.get("letters", [])
		var answers: Array = level.get("answers", [])
		var rack_key := _rack_signature(letters)
		if level_id > 220:
			if answers.size() != 4:
				errors.append("Stage %d must contain exactly 4 answers." % level_id)
			if known_racks.has(rack_key):
				errors.append("Stage %d repeats a letter rack." % level_id)
		known_racks[rack_key] = true
		var seen := {}
		for answer_value in answers:
			var answer := _normalize(str(answer_value))
			checked_answers += 1
			if seen.has(answer):
				errors.append("Stage %d repeats answer: %s" % [level_id, answer])
			seen[answer] = true
			if not dictionary.has(answer):
				errors.append("Stage %d answer is missing from the Persian dictionary: %s" % [level_id, answer])
			if not _can_form(answer, letters):
				errors.append("Stage %d answer cannot be formed from its letters: %s" % [level_id, answer])
	if not errors.is_empty():
		for error in errors:
			push_error(error)
		quit(1)
		return
	print("Baladi vocabulary validation passed: %d stages, %d answers, %d dictionary entries." % [
		levels_data.get("levels", []).size(), checked_answers, dictionary.size()
	])
	quit(0)

func _rack_signature(letters: Array) -> String:
	var values: Array[String] = []
	for value in letters:
		values.append(_normalize(str(value)))
	values.sort()
	var signature := ""
	for value in values:
		signature += value
	return signature

func _normalize(value: String) -> String:
	return value.strip_edges().replace("ي", "ی").replace("ك", "ک").replace("‌", "").replace("ـ", "")

func _can_form(word: String, letters: Array) -> bool:
	var available := {}
	for value in letters:
		var letter := _normalize(str(value))
		available[letter] = int(available.get(letter, 0)) + 1
	for index in range(word.length()):
		var character := word.substr(index, 1)
		if int(available.get(character, 0)) <= 0:
			return false
		available[character] = int(available[character]) - 1
	return true
