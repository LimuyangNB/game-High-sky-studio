extends TextureRect

func _get_drag_data(at_position: Vector2):
	var skill: Skill = get_meta("skill")
	
	# 创建拖拽预览
	var preview = TextureRect.new()
	preview.texture = skill.icon
	preview.size = Vector2(64, 64)
	set_drag_preview(preview)
	
	
	
	return {"skill": skill}
