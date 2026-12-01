class_name Store
extends RefCounted

const PATH := "user://reader.json"
const CACHE := "user://cache/"

var data := {
	"notes": {},
	"bookmarks": {},
	"confused": {},
	"read": {},
	"favorites": [],
	"font_size": 18,
	"token": "",
		"timer_left": 0,
	"resume": {},
	"last_file": "",
	"timer_choice": 1,
}

func _init() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for k in parsed:
			data[k] = parsed[k]
			
	for kind in ["bookmarks", "confused"]:
		var d: Dictionary = data[kind]
		for key in d:
			var fixed: Array = []
			for l in d[key]:
				fixed.append(int(l))
			d[key] = fixed

func save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))

func toggle_line(kind: String, key: String, line: int) -> void:
	var d: Dictionary = data[kind]
	var arr: Array = d.get(key, [])
	if arr.has(line):
		arr.erase(line)
	else:
		arr.append(line)
	if arr.is_empty():
		d.erase(key)
	else:
		d[key] = arr
	save()

func cache_get(key: String) -> String:
	var p := CACHE + key.md5_text()
	if FileAccess.file_exists(p):
		return FileAccess.open(p, FileAccess.READ).get_as_text()
	return ""

func cache_put(key: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(CACHE)
	var f := FileAccess.open(CACHE + key.md5_text(), FileAccess.WRITE)
	f.store_string(text)
	
func cache_size() -> int:
	var total := 0
	var d := DirAccess.open(CACHE)
	if d == null:
		return 0
	for f in d.get_files():
		total += FileAccess.get_file_as_bytes(CACHE + f).size()
	return total

func clear_cache() -> void:
	var d := DirAccess.open(CACHE)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
