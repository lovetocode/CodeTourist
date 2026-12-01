class_name GitHub
extends Node

const API := "https://api.github.com"
var token := ""

func fetch(url: String) -> Dictionary:
	var req := HTTPRequest.new()
	add_child(req)
	var headers := PackedStringArray(["User-Agent: CodeReader", "Accept: application/vnd.github+json"])
	if token != "":
		headers.append("Authorization: Bearer " + token)
	var err := req.request(url, headers)
	if err != OK:
		req.queue_free()
		return {"ok": false, "code": 0}
	var res: Array = await req.request_completed
	req.queue_free()
	var code: int = res[1]
	var body: PackedByteArray = res[3]
	return {
		"ok": res[0] == HTTPRequest.RESULT_SUCCESS and code == 200,
		"code": code,
		"text": body.get_string_from_utf8(),
	}

func search(term: String, language: String, small_only: bool) -> Dictionary:
	var q := term.strip_edges()
	if language != "":
		q += " language:" + language
	if small_only:
		q += " size:<500"
	q = q.strip_edges()
	if q == "":
		q = "stars:>1000"
	var url := API + "/search/repositories?per_page=30&sort=stars&q=" + q.uri_encode()
	var r: Dictionary = await fetch(url)
	if r["ok"]:
		var j = JSON.parse_string(r["text"])
		r["items"] = j.get("items", []) if j is Dictionary else []
	return r

func list_dir(repo: String, path: String) -> Dictionary:
	var url := "%s/repos/%s/contents/%s" % [API, repo, path.uri_encode().replace("%2F", "/")]
	var r: Dictionary = await fetch(url)
	if r["ok"]:
		var j = JSON.parse_string(r["text"])
		var entries: Array = j if j is Array else []
		entries.sort_custom(func(a, b):
			if a["type"] != b["type"]:
				return a["type"] == "dir"
			return a["name"].to_lower() < b["name"].to_lower())
		r["entries"] = entries
	return r
	
func repo_summary(repo: String) -> Dictionary:
	var info: Dictionary = await fetch("%s/repos/%s" % [API, repo])
	if not info["ok"]:
		return info
	var out := {"ok": true, "code": 200}
	var j = JSON.parse_string(info["text"])
	out["info"] = j if j is Dictionary else {}
	var langs: Dictionary = await fetch("%s/repos/%s/languages" % [API, repo])
	var lj = JSON.parse_string(langs["text"]) if langs["ok"] else null
	out["languages"] = lj if lj is Dictionary else {}
	var rd: Dictionary = await fetch("%s/repos/%s/readme" % [API, repo])
	var readme := ""
	if rd["ok"]:
		var rj = JSON.parse_string(rd["text"])
		if rj is Dictionary and rj.has("content"):
			var raw := Marshalls.base64_to_raw(str(rj["content"]).replace("\n", ""))
			readme = raw.get_string_from_utf8()
	out["readme"] = readme
	return out
