extends TextureRect

func _get_drag_data(_at_position: Vector2) -> Variant:
	if not has_meta("skill"):
		return null
	var skill: Skill = get_meta("skill") as Skill
	if skill == null or skill.icon == null:
		return null
	var preview := TextureRect.new()
	preview.texture = skill.icon
	preview.size = Vector2(64, 64)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {"skill": skill}
