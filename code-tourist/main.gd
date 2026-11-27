extends Control

const LANGS := ["Any", "C", "Pascal", "Assembly", "C++", "Python"]
const BLUE := Color(0.2, 0.4, 0.9, 0.3)
const RED := Color(0.9, 0.2, 0.2, 0.3)
const CLEAR := Color(0, 0, 0, 0)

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

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var t := Theme.new()
	t.default_font_size = 22
	theme = t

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

	var nav := HBoxContainer.new()
	nav.add_child(make_btn("Search", show_screen.bind("search")))
	nav.add_child(make_btn("Saved", open_saved))
	root.add_child(nav)

	status = Label.new()
	root.add_child(status)

	build_search(root)
	build_files(root)
	build_reader(root)
	build_saved(root)
	show_screen("search")

func make_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	return b

func show_screen(which: String) -> void:
	search_screen.visible = which == "search"
	files_screen.visible = which == "files"
	reader_screen.visible = which == "reader"
	saved_screen.visible = which == "saved"
	
	if which != "reader":
		stop_reading()

func error_text(r: Dictionary) -> String:
	var c: int = r.get("code", 0)
	if c == 403 or c == 429:
		return "GitHub rate limit hit. Wait a bit, or add a token in Saved."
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
	row.add_child(make_btn("Go", do_search))

	small_check = CheckBox.new()
	small_check.text = "Small repos only"
	small_check.button_pressed = true
	search_screen.add_child(small_check)

	results = ItemList.new()
	results.size_flags_vertical = Control.SIZE_EXPAND_FILL
	results.item_clicked.connect(func(i, _p, _b): open_repo(str(results.get_item_metadata(i))))
	search_screen.add_child(results)

func do_search() -> void:
	var lang: String = lang_pick.get_item_text(lang_pick.selected)
	if lang == "Any":
		lang = ""
	status.text = "Searching..."
	var r: Dictionary = await gh.search(term_edit.text, lang, small_check.button_pressed)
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
	row.add_child(fav_btn)
	files_screen.add_child(row)

	files_title = Label.new()
	files_screen.add_child(files_title)

	files_list = ItemList.new()
	files_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	files_list.item_clicked.connect(func(i, _p, _b): on_entry(i))
	files_screen.add_child(files_list)

func open_repo(full_name: String) -> void:
	repo = full_name
	path = ""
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

	var row := HBoxContainer.new()
	row.add_child(make_btn("< Back", func(): show_screen(came_from)))
	row.add_child(make_btn("A-", change_font.bind(-2)))
	row.add_child(make_btn("A+", change_font.bind(2)))
	row.add_child(make_btn("Bookmark", mark_line.bind("bookmarks")))
	row.add_child(make_btn("Confused", mark_line.bind("confused")))
	row.add_child(make_btn("Notes", func(): notes.visible = not notes.visible))
	row.add_child(make_btn("Done", mark_read))
	row.add_child(make_btn("GitHub", open_on_github))
	row.add_child(make_btn("License", open_repo_page))
	reader_screen.add_child(row)
	
	var row2 := HBoxContainer.new()
	row2.add_child(make_btn("Read", toggle_read))
	speed_btn = make_btn("Speed 1.0x", cycle_speed)
	row2.add_child(speed_btn)
	reader_screen.add_child(row2)
	

	file_title = Label.new()
	reader_screen.add_child(file_title)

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
	file_title.text = key
	show_screen("reader")
	var text := store.cache_get(key)
	if text == "":
		status.text = "Downloading..."
		var parts := key.split("/", true, 2)
		var url := "https://raw.githubusercontent.com/%s/%s/HEAD/%s" % [
			parts[0], parts[1], parts[2].uri_encode().replace("%2F", "/")]
		var r: Dictionary = await gh.fetch(url)
		if not r["ok"]:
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
		"c", "h", "cpp", "hpp", "cc":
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

	var tok := LineEdit.new()
	tok.placeholder_text = "GitHub token (optional, press Enter to save)"
	tok.secret = true
	tok.text = str(store.data["token"])
	tok.text_submitted.connect(func(t):
		store.data["token"] = t
		gh.token = t
		store.save())
	saved_screen.add_child(tok)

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
