extends TestCase


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func test_reports_build_scene_and_active_quests() -> void:
	var quest: QuestData = Quests.get_all()[0]
	Quests.advance(quest.id, 1)
	var text: String = Diagnostics.text("res://src/levels/bodega/bodega.tscn")
	assert_true(text.begins_with("build "), "build line first")
	assert_true("scene levels/bodega/bodega\n" in text, "scene without prefix or suffix")
	assert_true("%s:1" % quest.id in text, "active quest and its stage")


func test_no_quests_says_so() -> void:
	assert_true("quests none" in Diagnostics.text(""), "nothing started")


func test_long_quest_lists_are_counted_not_listed() -> void:
	var quests: Array[QuestData] = Quests.get_all()
	for quest: QuestData in quests:
		Quests.advance(quest.id, 1)
	var more: int = quests.size() - Diagnostics.MAX_QUESTS
	assert_true(" +%d" % more in Diagnostics.text(""), "the rest are counted")
