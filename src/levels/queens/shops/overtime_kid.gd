extends Interactable
## The kid by the racks at Overtime Sports (PR 113). The prompt sits above his
## head, as it does for other people, instead of across his face.


func get_prompt_anchor() -> Vector2:
	return global_position + Vector2(0.0, -64.0)
