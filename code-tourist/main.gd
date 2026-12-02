extends Control

const LANGS := ["Any","GDScript","C", "Pascal", "Assembly", "C++", "Python", "Arduino", "Pi Pico", "ESP32", "MicroPython", "STM32", "AVR"]
const BLUE := Color(0.2, 0.4, 0.9, 0.3)
const RED := Color(0.9, 0.2, 0.2, 0.3)
const CLEAR := Color(0, 0, 0, 0)

const TOPICS := {
	"Arduino": "arduino",
	"Pi Pico": "raspberry-pi-pico",
	"ESP32": "esp32",
	"MicroPython": "micropython",
	"STM32": "stm32",
	"AVR": "avr",
}

const PALETTES := {
	"Green":  {"bg": "000800", "fg": "33ff33", "btn": "0a2a0a", "hi": "1f5f1f"},
	"Amber":  {"bg": "120a00", "fg": "ffb000", "btn": "2a1a00", "hi": "5a3a00"},
	"Orange": {"bg": "0a0a0a", "fg": "ff7a1a", "btn": "251205", "hi": "5a2c0a"},
	"C64":    {"bg": "352879", "fg": "a79df0", "btn": "4a3c9a", "hi": "6c5eb5"},
	"Mono":   {"bg": "000000", "fg": "ffffff", "btn": "1a1a1a", "hi": "444444"},
}
var bg_rect: ColorRect

var store := Store.new()
var gh: GitHub

var search_screen: VBoxContainer
var files_screen: VBoxContainer
var reader_screen: VBoxContainer
var saved_screen: VBoxContainer
var status: Label

var term_edit: LineEdit
var lang_pick: OptionButton
var small_check: CheckBox
var results: ItemList

var repo := ""
var path := ""
var dir_entries: Array = []
var files_title: Label
var files_list: ItemList
var fav_btn: Button

var code: CodeEdit
var notes: TextEdit
var file_title: Label
var cur_key := ""
var came_from := "files"

var saved_list: ItemList
var saved_label: Label

const RATES := [0.75, 1.0, 1.25, 1.5]
var rate_idx := 1
var reading := false
var read_line := 0
var speed_btn: Button

const TIMER_CHOICES := [5, 10, 20, 30]
var timer_choice := 1
var timer: Timer
var time_left := 0
var timer_btn: Button
var timer_label: Label

var find_box: HBoxContainer
var find_edit: LineEdit
var find_count: Label
var func_box: VBoxContainer
var func_list: ItemList

var settings_screen: VBoxContainer
var theme_pick: OptionButton
var mins_pick: OptionButton
var font_label: Label
var cache_label: Label

var explain_box: VBoxContainer
var explain_label: Label
var explain_word := ""

var summary_box: VBoxContainer
var summary_label: Label
var summary_cache := {}

var loaded_key := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect = ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg_rect)
	apply_palette(str(store.data.get("palette", "Green")))
	
	timer_choice = int(store.data.get("timer_choice", 1))

	gh = GitHub.new()
	gh.token = str(store.data["token"])
	add_child(gh)
	
	DisplayServer.tts_set_utterance_callback(
		DisplayServer.TTS_UTTERANCE_ENDED, func(_id): speak_next.call_deferred())

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root := VBoxContainer.new()
	margin.add_child(root)
	
	timer = Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(on_tick)
	add_child(timer)
	time_left = int(store.data["timer_left"])
	if time_left <= 0:
		time_left = TIMER_CHOICES[timer_choice] * 60

		
	var nav := HBoxContainer.new()
	nav.add_child(make_btn("Search", show_screen.bind("search")))
	nav.add_child(make_btn("Saved", open_saved))
	nav.add_child(make_btn("Settings", open_settings))
	nav.add_child(make_btn("Mins", cycle_mins))
	timer_btn = make_btn("Start", toggle_timer)
	nav.add_child(timer_btn)
	timer_label = Label.new()
	nav.add_child(timer_label)
	root.add_child(nav)
	
	status = Label.new()
	root.add_child(status)

	build_search(root)
	build_files(root)
	build_reader(root)
	build_saved(root)
	build_settings(root)
	update_timer_ui()
	show_screen("search")

func make_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	b.custom_minimum_size = Vector2(0, 56)
	return b

func show_screen(which: String) -> void:
	search_screen.visible = which == "search"
	files_screen.visible = which == "files"
	reader_screen.visible = which == "reader"
	saved_screen.visible = which == "saved"
	settings_screen.visible = which == "settings"
	
	if which != "reader":
		stop_reading()
	
	if which != "reader":
		save_session()
		
func error_text(r: Dictionary) -> String:
	var c: int = r.get("code", 0)
	if c == 403 or c == 429:
		return "GitHub rate limit hit. Wait a bit, or add a token in Settings."
	if c == 0:
		return "No connection, or the request failed."
	return "Error " + str(c)

# ---------------- SEARCH ----------------

func build_search(root: Control) -> void:
	search_screen = VBoxContainer.new()
	search_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(search_screen)

	var row := HBoxContainer.new()
	search_screen.add_child(row)
	term_edit = LineEdit.new()
	term_edit.placeholder_text = "Search (e.g. snake game)"
	term_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	term_edit.text_submitted.connect(func(_t): do_search())
	row.add_child(term_edit)
	lang_pick = OptionButton.new()
	for l in LANGS:
		lang_pick.add_item(l)
	row.add_child(lang_pick)
	var go := make_btn("Go", do_search)
	go.custom_minimum_size = Vector2(100, 64)
	row.add_child(go)

	small_check = CheckBox.new()
	small_check.text = "Small repos only"
	small_check.button_pressed = true
	search_screen.add_child(small_check)
	
	search_screen.add_child(make_btn("Resume last file", resume_last))

	results = ItemList.new()
	results.size_flags_vertical = Control.SIZE_EXPAND_FILL
	results.item_clicked.connect(func(i, _p, _b): open_repo(str(results.get_item_metadata(i))))
	search_screen.add_child(results)

func do_search() -> void:
	var lang: String = lang_pick.get_item_text(lang_pick.selected)
	var term := term_edit.text
	if TOPICS.has(lang):
		term += " topic:" + TOPICS[lang]
		lang = ""
	elif lang == "Any":
		lang = ""
	status.text = "Searching..."
	var r: Dictionary = await gh.search(term, lang, small_check.button_pressed)
	if not r["ok"]:
		status.text = error_text(r)
		return
	status.text = "%d repos" % r["items"].size()
	results.clear()
	for it in r["items"]:
		var d = it.get("description")
		if d == null:
			d = ""
		var label := "%s  (%d stars)  %s" % [it["full_name"], int(it["stargazers_count"]), str(d).left(60)]
		var idx := results.add_item(label)
		results.set_item_metadata(idx, it["full_name"])

# ---------------- FILE BROWSER ----------------

func build_files(root: Control) -> void:
	files_screen = VBoxContainer.new()
	files_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(files_screen)

	var row := HBoxContainer.new()
	row.add_child(make_btn("< Up", go_up))
	fav_btn = make_btn("Favorite", toggle_fav)
	row.add_child(make_btn("Repo page", func(): OS.shell_open("https://github.com/" + repo)))
	row.add_child(make_btn("Summary", show_summary))
	row.add_child(fav_btn)
	files_screen.add_child(row)

	files_title = Label.new()
	files_screen.add_child(files_title)

	build_summary(files_screen)

	files_list = ItemList.new()
	files_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	files_list.item_clicked.connect(func(i, _p, _b): on_entry(i))
	files_screen.add_child(files_list)

func open_repo(full_name: String) -> void:
	repo = full_name
	path = ""
	summary_box.visible = false
	show_screen("files")
	load_dir()

func load_dir() -> void:
	files_title.text = repo + "/" + path
	fav_btn.text = "Unfavorite" if store.data["favorites"].has(repo) else "Favorite"
	status.text = "Loading..."
	var r: Dictionary = await gh.list_dir(repo, path)
	if not r["ok"]:
		status.text = error_text(r)
		return
	status.text = ""
	dir_entries = r["entries"]
	files_list.clear()
	for e in dir_entries:
		var label: String = e["name"]
		if e["type"] == "dir":
			label = "[dir] " + label
		elif store.data["read"].has(repo + "/" + e["path"]):
			label = "[read] " + label
		files_list.add_item(label)

func go_up() -> void:
	if path == "":
		show_screen("search")
		return
	path = path.get_base_dir()
	load_dir()

func toggle_fav() -> void:
	var favs: Array = store.data["favorites"]
	if favs.has(repo):
		favs.erase(repo)
	else:
		favs.append(repo)
	store.save()
	fav_btn.text = "Unfavorite" if favs.has(repo) else "Favorite"

func on_entry(i: int) -> void:
	var e: Dictionary = dir_entries[i]
	if e["type"] == "dir":
		path = e["path"]
		load_dir()
	elif e["type"] == "file":
		if int(e.get("size", 0)) > 300000:
			status.text = "File too big (over 300 KB)."
			return
		came_from = "files"
		open_file(repo + "/" + e["path"])

# ---------------- READER ----------------

func build_reader(root: Control) -> void:
	reader_screen = VBoxContainer.new()
	reader_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(reader_screen)

	var row := HFlowContainer.new()
	row.add_child(make_btn("< Back", func(): show_screen(came_from)))
	row.add_child(make_btn("A-", change_font.bind(-2)))
	row.add_child(make_btn("A+", change_font.bind(2)))
	row.add_child(make_btn("Bookmark", mark_line.bind("bookmarks")))
	row.add_child(make_btn("Confused", mark_line.bind("confused")))
	row.add_child(make_btn("Notes", func(): notes.visible = not notes.visible))
	row.add_child(make_btn("Done", mark_read))
	row.add_child(make_btn("GitHub", open_on_github))
	row.add_child(make_btn("License", open_repo_page))
	row.add_child(make_btn("Find", toggle_find))
	row.add_child(make_btn("Funcs", toggle_funcs))
	reader_screen.add_child(row)
	
	var row2 := HBoxContainer.new()
	row2.add_child(make_btn("Read", toggle_read))
	speed_btn = make_btn("Speed 1.0x", cycle_speed)
	row2.add_child(speed_btn)
	reader_screen.add_child(row2)
	
	
	
	row2.add_child(make_btn("Explain", explain))
	

	file_title = Label.new()
	reader_screen.add_child(file_title)
	
	explain_box = VBoxContainer.new()
	explain_box.visible = false
	explain_label = Label.new()
	explain_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explain_box.add_child(explain_label)
	var erow := HFlowContainer.new()
	erow.add_child(make_btn("Search web", search_word))
	erow.add_child(make_btn("Close", func(): explain_box.visible = false))
	explain_box.add_child(erow)
	reader_screen.add_child(explain_box)
	
	build_find(reader_screen)
	build_funcs(reader_screen)

	code = CodeEdit.new()
	code.size_flags_vertical = Control.SIZE_EXPAND_FILL
	code.editable = false
	code.virtual_keyboard_enabled = false
	code.gutters_draw_line_numbers = true
	code.gutters_draw_fold_gutter = true
	code.line_folding = true
	code.highlight_all_occurrences = true
	code.highlight_current_line = true
	code.scroll_smooth = true
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["monospace", "Courier New"])
	code.add_theme_font_override("font", mono)
	code.add_theme_font_size_override("font_size", int(store.data["font_size"]))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("101418")
	for s in ["normal", "focus", "read_only"]:
		code.add_theme_stylebox_override(s, bg)
	code.add_theme_color_override("font_color", Color("ffffff"))
	code.add_theme_color_override("font_readonly_color", Color("ffffff"))
	code.add_theme_color_override("font_selected_color", Color("ffffff"))
	code.add_theme_color_override("line_number_color", Color("c0c8d0"))
	code.add_theme_color_override("current_line_color", Color(1, 1, 1, 0.14))
	code.add_theme_color_override("word_highlighted_color", Color(1, 0.9, 0.2, 0.35))
	reader_screen.add_child(code)

	notes = TextEdit.new()
	notes.custom_minimum_size.y = 200
	notes.placeholder_text = "Your notes on this file..."
	notes.visible = false
	notes.text_changed.connect(on_notes_changed)
	reader_screen.add_child(notes)

func open_file(key: String, jump_line: int = 0) -> void:
	cur_key = key
	explain_box.visible = false
	func_box.visible = false
	if jump_line == 0:
		jump_line = int(store.data["resume"].get(key, 0))
	file_title.text = key
	show_screen("reader")
	var text := store.cache_get(key)
	if text == "":
		status.text = "Downloading..."
		var parts := key.split("/", true, 2)
		var url := "https://raw.githubusercontent.com/%s/%s/HEAD/%s" % [
			parts[0], parts[1], parts[2].uri_encode().replace("%2F", "/")]
		var r: Dictionary = await gh.fetch(url)
		if cur_key != key:
			return
		if not r["ok"]:
			code.text = ""
			loaded_key = key
			status.text = error_text(r)
			return
		text = r["text"]
		if text.length() > 300000:
			text = text.left(300000) + "\n// ...file cut off (too big)"
		store.cache_put(key, text)
	status.text = ""
	code.text = text
	code.syntax_highlighter = make_highlighter(key.get_extension().to_lower())
	notes.text = str(store.data["notes"].get(key, ""))
	for l in store.data["bookmarks"].get(key, []):
		code.set_line_background_color(int(l), BLUE)
	for l in store.data["confused"].get(key, []):
		code.set_line_background_color(int(l), RED)
	if jump_line > 0:
		code.set_caret_line(jump_line)
		code.center_viewport_to_caret()

func line_color(line: int) -> Color:
	if store.data["confused"].get(cur_key, []).has(line):
		return RED
	if store.data["bookmarks"].get(cur_key, []).has(line):
		return BLUE
	return CLEAR

func mark_line(kind: String) -> void:
	if cur_key == "":
		return
	var line := code.get_caret_line()
	store.toggle_line(kind, cur_key, line)
	code.set_line_background_color(line, line_color(line))
	status.text = "Line %d updated (tap a line first to pick it)" % (line + 1)

func mark_read() -> void:
	store.data["read"][cur_key] = true
	store.save()
	status.text = "Marked read. Files read: %d" % store.data["read"].size()
	
func toggle_read() -> void:
	if reading:
		stop_reading()
		return
	if cur_key == "":
		return
	reading = true
	read_line = code.get_caret_line()
	speak_next()

func stop_reading() -> void:
	reading = false
	DisplayServer.tts_stop()

func cycle_speed() -> void:
	rate_idx = (rate_idx + 1) % RATES.size()
	speed_btn.text = "Speed %.2fx" % RATES[rate_idx]

func speak_next() -> void:
	if not reading:
		return
	while read_line < code.get_line_count() and code.get_line(read_line).strip_edges() == "":
		read_line += 1
	if read_line >= code.get_line_count():
		stop_reading()
		return
	code.set_caret_line(read_line)
	code.center_viewport_to_caret()
	var voices := DisplayServer.tts_get_voices_for_language("en")
	var voice: String = "" if voices.is_empty() else voices[0]
	DisplayServer.tts_speak(spoken(code.get_line(read_line)), voice, 100, 1.0, RATES[rate_idx], read_line)
	read_line += 1

func spoken(line: String) -> String:
	var s := line
	var swaps := [["->", " arrow "], ["==", " equals equals "], ["!=", " not equals "],
		["=", " equals "], ["{", " open brace "], ["}", " close brace "],
		["(", " open paren "], [")", " close paren "], ["[", " open bracket "],
		["]", " close bracket "], [";", " "], ["*", " star "], ["&", " address of "],
		["//", " comment "], ["#", " hash "], ["++", " plus plus "], [",", ", "]]
	for p in swaps:
		s = s.replace(p[0], p[1])
	return s

func change_font(delta: int) -> void:
	var s := clampi(int(store.data["font_size"]) + delta, 10, 48)
	store.data["font_size"] = s
	code.add_theme_font_size_override("font_size", s)
	store.save()

func on_notes_changed() -> void:
	store.data["notes"][cur_key] = notes.text
	store.save()

func make_highlighter(ext: String) -> CodeHighlighter:
	var h := CodeHighlighter.new()
	h.number_color = Color("ffb454")
	h.symbol_color = Color("f0f0f0")
	h.function_color = Color("7cc7ff")
	h.member_variable_color = Color("ffffff")
	var comment := Color("9fb0a0")
	var str_col := Color("b5f08c")
	var kw_col := Color("e0a3ff")
	var fold_case := false
	var kw: Array = []
	match ext:
		"c", "h", "cpp", "hpp", "cc", "ino":
			kw = ["if","else","for","while","do","switch","case","default","break","continue","return","goto","typedef","struct","union","enum","sizeof","static","const","extern","void","int","char","float","double","long","short","unsigned","signed","volatile","register","inline","class","public","private","new","delete"]
			h.add_color_region("//", "", comment, true)
			h.add_color_region("/*", "*/", comment)
			h.add_color_region("#", "",Color("ffd98a") , true)
			h.add_color_region("\"", "\"", str_col, true)
			h.add_color_region("'", "'", str_col, true)
		"pas", "pp", "inc", "lpr", "dpr":
			fold_case = true
			kw = ["program","unit","uses","interface","implementation","begin","end","var","const","type","procedure","function","if","then","else","for","to","downto","do","while","repeat","until","case","of","record","array","string","integer","boolean","real","byte","word","char","nil","not","and","or","xor","div","mod","with","class","object","private","public","try","finally","except","exit","result"]
			h.add_color_region("//", "", comment, true)
			h.add_color_region("{", "}", comment)
			h.add_color_region("(*", "*)", comment)
			h.add_color_region("'", "'", str_col, true)
		"s", "asm":
			kw = ["mov","movz","movk","ldr","str","ldp","stp","add","sub","mul","madd","cmp","b","bl","br","blr","ret","cbz","cbnz","svc","adrp","adr","and","orr","eor","lsl","lsr","asr","push","pop","call","jmp","je","jne","jz","jnz","lea","xor","inc","dec","test","int","syscall","db","dw","dd","dq","format","entry","section"]
			h.add_color_region("//", "", comment, true)
			h.add_color_region(";", "", comment, true)
			h.add_color_region("/*", "*/", comment)
			h.add_color_region("\"", "\"", str_col, true)
		"gd":
			kw = ["if","elif","else","for","while","match","break","continue","pass","return","func","class","class_name","extends","var","const","static","signal","enum","await","in","is","as","and","or","not","self","true","false","null","void","preload","export","onready","tool","super"]
			h.add_color_region("#", "", comment, true)
			h.add_color_region("\"\"\"", "\"\"\"", str_col)
			h.add_color_region("\"", "\"", str_col, true)
			h.add_color_region("'", "'", str_col, true)
		_:
			h.add_color_region("//", "", comment, true)
			h.add_color_region("#", "", comment, true)
			h.add_color_region("\"", "\"", str_col, true)
	for w in kw:
		h.add_keyword_color(w, kw_col)
		if fold_case:
			h.add_keyword_color(w.to_upper(), kw_col)
			h.add_keyword_color(w.capitalize(), kw_col)
	return h

# ---------------- SAVED ----------------

func build_saved(root: Control) -> void:
	saved_screen = VBoxContainer.new()
	saved_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(saved_screen)

	var row := HBoxContainer.new()
	row.add_child(make_btn("Favorites", show_saved.bind("fav")))
	row.add_child(make_btn("Bookmarks", show_saved.bind("bookmarks")))
	row.add_child(make_btn("Review", show_saved.bind("confused")))
	saved_screen.add_child(row)

	saved_label = Label.new()
	saved_screen.add_child(saved_label)

	saved_list = ItemList.new()
	saved_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	saved_list.item_clicked.connect(func(i, _p, _b): on_saved(i))
	saved_screen.add_child(saved_list)

func open_saved() -> void:
	show_screen("saved")
	show_saved("fav")

func show_saved(mode: String) -> void:
	saved_list.clear()
	saved_label.text = "Files read: %d" % store.data["read"].size()
	if mode == "fav":
		for r in store.data["favorites"]:
			var i := saved_list.add_item(str(r))
			saved_list.set_item_metadata(i, {"repo": r})
	else:
		var d: Dictionary = store.data[mode]
		for key in d:
			for l in d[key]:
				var n := int(l)
				var i := saved_list.add_item("%s  line %d   [%s]" % [key.get_file(), n + 1, key.get_base_dir()])
				saved_list.set_item_metadata(i, {"key": key, "line": n})

func on_saved(i: int) -> void:
	var m: Dictionary = saved_list.get_item_metadata(i)
	if m.has("repo"):
		open_repo(m["repo"])
	else:
		came_from = "saved"
		open_file(m["key"], m["line"])
		
func open_on_github() -> void:
	if cur_key == "":
		return
	var parts := cur_key.split("/", true, 2)
	var file_path: String = parts[2].uri_encode().replace("%2F", "/")
	OS.shell_open("https://github.com/%s/%s/blob/HEAD/%s" % [parts[0], parts[1], file_path])

func open_repo_page() -> void:
	if cur_key == "":
		return
	var parts := cur_key.split("/", true, 2)
	OS.shell_open("https://github.com/%s/%s" % [parts[0], parts[1]])
	
func box(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(2)
	s.set_content_margin_all(8)
	return s

func cycle_theme() -> void:
	var names := PALETTES.keys()
	var i := names.find(str(store.data.get("palette", "Green")))
	apply_palette(names[(i + 1) % names.size()])

func apply_palette(pname: String) -> void:
	var p: Dictionary = PALETTES[pname]
	var bg := Color(p["bg"])
	var fg := Color(p["fg"])
	var btn := Color(p["btn"])
	var hi := Color(p["hi"])
	var t := Theme.new()
	t.default_font_size = 22
	for type in ["Button", "OptionButton"]:
		t.set_stylebox("normal", type, box(btn, fg))
		t.set_stylebox("hover", type, box(hi, fg))
		t.set_stylebox("pressed", type, box(fg, fg))
		t.set_stylebox("focus", type, box(btn, fg))
		t.set_color("font_color", type, fg)
		t.set_color("font_hover_color", type, fg)
		t.set_color("font_pressed_color", type, bg)
		t.set_color("font_focus_color", type, fg)
	t.set_color("font_color", "Label", fg)
	for state in ["normal", "pressed", "hover", "hover_pressed", "focus"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "CheckBox", fg)
	for type in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", type, box(bg, fg))
		t.set_stylebox("focus", type, box(bg, fg))
		t.set_color("font_color", type, fg)
	t.set_color("font_placeholder_color", "LineEdit", fg.darkened(0.4))
	t.set_color("caret_color", "LineEdit", fg)
	t.set_stylebox("panel", "ItemList", box(bg, fg))
	t.set_stylebox("selected", "ItemList", box(hi, fg))
	t.set_stylebox("selected_focus", "ItemList", box(hi, fg))
	t.set_color("font_color", "ItemList", fg)
	t.set_color("font_selected_color", "ItemList", fg)
	t.set_stylebox("panel", "PopupMenu", box(bg, fg))
	t.set_stylebox("hover", "PopupMenu", box(hi, fg))
	t.set_color("font_color", "PopupMenu", fg)
	t.set_color("font_hover_color", "PopupMenu", fg)
	theme = t
	bg_rect.color = bg
	store.data["palette"] = pname
	store.save()

func cycle_mins() -> void:
	if not timer.is_stopped():
		return
	timer_choice = (timer_choice + 1) % TIMER_CHOICES.size()
	store.data["timer_choice"] = timer_choice
	time_left = TIMER_CHOICES[timer_choice] * 60
	update_timer_ui()

func toggle_timer() -> void:
	if not timer.is_stopped():
		pause_timer()
		return
	if time_left <= 0:
		time_left = TIMER_CHOICES[timer_choice] * 60
	timer.start()
	update_timer_ui()

func pause_timer() -> void:
	timer.stop()
	save_session()
	update_timer_ui()

func on_tick() -> void:
	time_left -= 1
	if time_left % 10 == 0:
		save_session()
	if time_left <= 0:
		time_left = 0
		timer.stop()
		stop_reading()
		save_session()
		status.text = "Time's up! Nice reading."
		Input.vibrate_handheld(500)
	update_timer_ui()

func update_timer_ui() -> void:
	timer_label.text = "%d:%02d" % [int(time_left / 60.0), time_left % 60]
	timer_btn.text = "Pause" if not timer.is_stopped() else "Start"

func save_session() -> void:
	store.data["timer_left"] = time_left
	if cur_key != "" and loaded_key == cur_key:
		store.data["resume"][cur_key] = code.get_caret_line()
		store.data["last_file"] = cur_key
	store.save()

func resume_last() -> void:
	var k := str(store.data["last_file"])
	if k == "":
		status.text = "Nothing to resume yet."
		return
	came_from = "search"
	open_file(k)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if timer and not timer.is_stopped():
			pause_timer()
		else:
			save_session()
			
func build_settings(root: Control) -> void:
	settings_screen = VBoxContainer.new()
	settings_screen.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(settings_screen)

	settings_screen.add_child(make_label("Theme"))
	theme_pick = OptionButton.new()
	for n in PALETTES.keys():
		theme_pick.add_item(n)
	theme_pick.selected = PALETTES.keys().find(str(store.data.get("palette", "Green")))
	theme_pick.item_selected.connect(func(i): apply_palette(theme_pick.get_item_text(i)))
	settings_screen.add_child(theme_pick)

	settings_screen.add_child(make_label("Code font size"))
	var frow := HBoxContainer.new()
	frow.add_child(make_btn("A-", settings_font.bind(-2)))
	font_label = make_label("Size: %d" % int(store.data["font_size"]))
	frow.add_child(font_label)
	frow.add_child(make_btn("A+", settings_font.bind(2)))
	settings_screen.add_child(frow)

	settings_screen.add_child(make_label("Default reading timer"))
	mins_pick = OptionButton.new()
	for m in TIMER_CHOICES:
		mins_pick.add_item("%d min" % m)
	mins_pick.selected = timer_choice
	mins_pick.item_selected.connect(func(i):
		timer_choice = i
		store.data["timer_choice"] = i
		store.save()
		if timer.is_stopped():
			time_left = TIMER_CHOICES[i] * 60
			update_timer_ui())
	settings_screen.add_child(mins_pick)

	settings_screen.add_child(make_label("GitHub token (optional)"))
	var tok := LineEdit.new()
	tok.placeholder_text = "Paste token, press Enter to save"
	tok.secret = true
	tok.text = str(store.data["token"])
	tok.text_submitted.connect(func(t):
		store.data["token"] = t
		gh.token = t
		store.save()
		status.text = "Token saved.")
	settings_screen.add_child(tok)

	cache_label = make_label("")
	settings_screen.add_child(cache_label)
	settings_screen.add_child(make_btn("Clear cache", func():
		store.clear_cache()
		refresh_cache_label()))

func make_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	return l

func settings_font(delta: int) -> void:
	change_font(delta)
	font_label.text = "Size: %d" % int(store.data["font_size"])

func refresh_cache_label() -> void:
	cache_label.text = "Cache: %.1f KB" % (store.cache_size() / 1024.0)

func open_settings() -> void:
	show_screen("settings")
	refresh_cache_label()
	
func explain() -> void:
	if cur_key == "":
		return
	var w := code.get_word_under_caret().strip_edges()
	if w == "":
		status.text = "Tap in the middle of a word first."
		return
	explain_word = w
	var info := Glossary.lookup(w, cur_key.get_extension().to_lower())
	if info == "":
		info = "No built-in entry yet. Try Search web."
	explain_label.text = "%s: %s" % [w, info]
	explain_box.visible = true

func search_word() -> void:
	if explain_word == "":
		return
	var q := explain_word + " " + cur_key.get_extension() + " programming"
	OS.shell_open("https://duckduckgo.com/?q=" + q.uri_encode())
	
	# ---------------- FIND IN FILE ----------------

func build_find(parent: Control) -> void:
	find_box = HBoxContainer.new()
	find_box.visible = false
	find_edit = LineEdit.new()
	find_edit.placeholder_text = "Find in file"
	find_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	find_edit.text_submitted.connect(func(_t): find_step(1))
	find_edit.text_changed.connect(func(_t): update_find_count())
	find_box.add_child(find_edit)
	find_count = Label.new()
	find_box.add_child(find_count)
	find_box.add_child(make_btn("Prev", find_step.bind(-1)))
	find_box.add_child(make_btn("Next", find_step.bind(1)))
	find_box.add_child(make_btn("X", toggle_find))
	parent.add_child(find_box)

func toggle_find() -> void:
	find_box.visible = not find_box.visible
	if find_box.visible:
		find_edit.grab_focus()
		update_find_count()
	else:
		code.deselect()

func count_matches(q: String) -> int:
	if q == "":
		return 0
	var n := 0
	for i in code.get_line_count():
		var text := code.get_line(i)
		var from := 0
		while true:
			var c := text.findn(q, from)
			if c == -1:
				break
			n += 1
			from = c + q.length()
	return n

func update_find_count() -> void:
	find_count.text = "%d found" % count_matches(find_edit.text)

func find_in_line(text: String, q: String, dir: int, limit: int) -> int:
	if dir > 0:
		return text.findn(q, limit)
	var best := -1
	var from := 0
	while true:
		var c := text.findn(q, from)
		if c == -1 or c >= limit:
			break
		best = c
		from = c + 1
	return best

func find_step(dir: int) -> void:
	var q := find_edit.text
	if q == "" or cur_key == "":
		return
	var total := code.get_line_count()
	var line := code.get_caret_line()
	var col := code.get_caret_column()
	if code.has_selection():
		if dir > 0:
			line = code.get_selection_to_line()
			col = code.get_selection_to_column()
		else:
			line = code.get_selection_from_line()
			col = code.get_selection_from_column()
	for i in total + 1:
		var idx := posmod(line + i * dir, total)
		var text := code.get_line(idx)
		var limit := 0
		if dir > 0:
			limit = col if i == 0 else 0
		else:
			limit = col if i == 0 else text.length() + 1
		var c := find_in_line(text, q, dir, limit)
		if c != -1:
			code.select(idx, c, idx, c + q.length())
			code.center_viewport_to_caret()
			update_find_count()
			return
	find_count.text = "0 found"

# ---------------- JUMP TO FUNCTION ----------------

func build_funcs(parent: Control) -> void:
	func_box = VBoxContainer.new()
	func_box.visible = false
	func_list = ItemList.new()
	func_list.custom_minimum_size.y = 300
	func_list.item_clicked.connect(func(i, _p, _b): jump_to_func(i))
	func_box.add_child(func_list)
	func_box.add_child(make_btn("Close", func(): func_box.visible = false))
	parent.add_child(func_box)

func func_regex(ext: String) -> RegEx:
	var re := RegEx.new()
	match ext:
		"c", "h", "cpp", "hpp", "cc":
			re.compile(r"^[A-Za-z_][\w \t\*:&<>,]*[ \t\*&]([A-Za-z_]\w*)[ \t]*\([^;]*$")
		"pas", "pp", "inc", "lpr", "dpr":
			re.compile(r"(?i)^\s*(?:class\s+)?(?:procedure|function|constructor|destructor)\s+([A-Za-z_][\w\.]*)")
		"s", "asm":
			re.compile(r"^([A-Za-z_][\w$]*):")
		_:
			re.compile(r"^\s*(?:static\s+)?(?:func|def|function|fn)\s+([A-Za-z_]\w*)")
	return re

func toggle_funcs() -> void:
	if func_box.visible:
		func_box.visible = false
		return
	if cur_key == "":
		return
	var re := func_regex(cur_key.get_extension().to_lower())
	func_list.clear()
	for i in code.get_line_count():
		var m := re.search(code.get_line(i))
		if m == null:
			continue
		var fname := m.get_string(1)
		if fname in ["if", "for", "while", "switch", "return", "else", "sizeof"]:
			continue
		var idx := func_list.add_item("%s   (line %d)" % [fname, i + 1])
		func_list.set_item_metadata(idx, i)
	if func_list.item_count == 0:
		status.text = "No functions found in this file."
		return
	func_box.visible = true

func jump_to_func(i: int) -> void:
	var line := int(func_list.get_item_metadata(i))
	code.set_caret_line(line)
	code.set_caret_column(0)
	code.center_viewport_to_caret()
	func_box.visible = false
	
# ---------------- REPO SUMMARY ----------------

func build_summary(parent: Control) -> void:
	summary_box = VBoxContainer.new()
	summary_box.visible = false
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 300
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	summary_label = Label.new()
	summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(summary_label)
	summary_box.add_child(scroll)
	summary_box.add_child(make_btn("Close summary", func(): summary_box.visible = false))
	parent.add_child(summary_box)

func show_summary() -> void:
	if summary_box.visible:
		summary_box.visible = false
		return
	if repo == "":
		return
	var which := repo
	if not summary_cache.has(which):
		status.text = "Loading summary..."
		var r: Dictionary = await gh.repo_summary(which)
		if not r["ok"]:
			status.text = error_text(r)
			return
		status.text = ""
		summary_cache[which] = format_summary(r)
	if which != repo:
		return
	summary_label.text = summary_cache[which]
	summary_box.visible = true

func format_summary(r: Dictionary) -> String:
	var info: Dictionary = r["info"]
	var lines: Array = []
	var desc = info.get("description")
	if desc != null:
		lines.append(str(desc))
	var lic = info.get("license")
	var lic_name := "none listed"
	if lic is Dictionary:
		lic_name = str(lic.get("name", "unknown"))
	lines.append("Stars: %d   Size: %d KB   License: %s" % [
		int(info.get("stargazers_count", 0)), int(info.get("size", 0)), lic_name])
	var langs: Dictionary = r["languages"]
	var total := 0.0
	for k in langs:
		total += float(langs[k])
	if total > 0.0:
		var parts: Array = []
		for k in langs:
			parts.append("%s %d%%" % [k, int(round(float(langs[k]) / total * 100.0))])
		lines.append("Languages: " + ", ".join(parts))
	var readme := str(r["readme"]).strip_edges()
	if readme != "":
		lines.append("")
		lines.append("README:")
		lines.append(readme.left(1500))
	return "\n".join(lines)
