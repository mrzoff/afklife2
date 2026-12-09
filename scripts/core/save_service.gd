class_name SaveService
extends RefCounted
## JSON save service with validation and a recoverable backup/replace sequence.

const SAVE_PATH := "user://afk_island_save.json"


static func load_game(path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": true, "found": false, "data": {}}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false, "found": true, "error": "Cannot open save: %s" % error_string(FileAccess.get_open_error())}
	var json := JSON.new()
	var parse_result := json.parse(file.get_as_text())
	file.close()
	if parse_result != OK:
		return {"ok": false, "found": true, "error": "Save JSON is invalid: %s" % json.get_error_message()}
	var normalized := GameSaveData.normalize(json.data)
	if normalized.is_empty():
		return {"ok": false, "found": true, "error": "Save schema is unsupported or contains invalid data"}
	return {"ok": true, "found": true, "data": normalized}


static func save_game(data: Dictionary, path: String = SAVE_PATH) -> bool:
	var normalized := GameSaveData.normalize(data)
	if normalized.is_empty():
		push_error("SaveService: refusing to write invalid game state")
		return false

	normalized["last_save_utc"] = int(Time.get_unix_time_from_system())
	var temporary_path := path + ".tmp"
	var backup_path := path + ".bak"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveService: cannot create temporary save: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(normalized, "\t"))
	file.flush()
	file.close()

	var absolute_path := ProjectSettings.globalize_path(path)
	var absolute_temporary := ProjectSettings.globalize_path(temporary_path)
	var absolute_backup := ProjectSettings.globalize_path(backup_path)
	var had_original := FileAccess.file_exists(path)

	if had_original:
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(absolute_backup)
		var backup_error := DirAccess.rename_absolute(absolute_path, absolute_backup)
		if backup_error != OK:
			DirAccess.remove_absolute(absolute_temporary)
			push_error("SaveService: could not preserve previous save: %s" % error_string(backup_error))
			return false

	var replace_error := DirAccess.rename_absolute(absolute_temporary, absolute_path)
	if replace_error != OK:
		if had_original and FileAccess.file_exists(backup_path):
			DirAccess.rename_absolute(absolute_backup, absolute_path)
		DirAccess.remove_absolute(absolute_temporary)
		push_error("SaveService: could not replace save: %s" % error_string(replace_error))
		return false

	data.clear()
	data.merge(normalized, true)
	return true
