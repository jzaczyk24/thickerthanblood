class_name Diagnostics
extends RefCounted
## The lines a bug report needs, shown at the bottom of the F3 overlay: which
## build, which scene and which quests are under way. Debug builds only; the
## overlay never asks for them in a release build.

## Written into a build's source tree by tools/macos/release.sh, never committed.
const BUILD_INFO: String = "res://build_info.json"
## Quests listed before the rest are only counted, to keep the overlay small.
const MAX_QUESTS: int = 3

static var _build: String = ""


## The build's version and commit, such as "0.1.0 a544886 2026-12-23".
## Running from the editor it is "dev" and the checked-out commit.
static func build_label() -> String:
	if _build.is_empty():
		_build = _read_build()
	return _build


static func text(scene_path: String) -> String:
	var lines := PackedStringArray()
	lines.append("build " + build_label())
	lines.append("scene " + scene_path.trim_prefix("res://src/").trim_suffix(".tscn"))
	var active := PackedStringArray()
	for quest: QuestData in Quests.journal():
		if Quests.is_active(quest.id):
			active.append("%s:%d" % [quest.id, Quests.stage(quest.id)])
	if active.is_empty():
		lines.append("quests none")
	else:
		var more: int = active.size() - MAX_QUESTS
		if more > 0:
			active.resize(MAX_QUESTS)
			active.append("+%d" % more)
		lines.append("quests " + " ".join(active))
	return "\n".join(lines)


static func _read_build() -> String:
	if FileAccess.file_exists(BUILD_INFO):
		var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(BUILD_INFO))
		if info is Dictionary:
			var data: Dictionary = info
			return "%s %s %s" % [data.get("version", "?"), data.get("commit", "?"), data.get("date", "?")]
	var commit: String = _git_commit("res://.git")
	return "dev " + commit if not commit.is_empty() else "dev"


## The short hash of HEAD, read from the .git folder; empty if there isn't one
## (an export, or a linked worktree, where .git is a file).
static func _git_commit(git_dir: String) -> String:
	var head: String = FileAccess.get_file_as_string(git_dir + "/HEAD").strip_edges()
	if head.begins_with("ref: "):
		var ref: String = head.trim_prefix("ref: ")
		head = FileAccess.get_file_as_string(git_dir + "/" + ref).strip_edges()
		if head.is_empty():
			for line: String in FileAccess.get_file_as_string(git_dir + "/packed-refs").split("\n"):
				if line.ends_with(" " + ref):
					head = line.get_slice(" ", 0)
	return head.left(7)
