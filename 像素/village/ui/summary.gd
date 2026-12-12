extends Control

func fill(state: Dictionary, face: Font) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flavor: String = ["","震惊吐槽","捧哏顺演","务实问价"][state.choice]
	var outcome: String = {"untouched":"没有翻桶","safe":"没被看见，拿到钢块","caught":"被大爷发现，仍拿到钢块"}[state.bin]
	var ice := "没拿到"
	if state.choice == 2:
		ice = "已吃掉" if state.ate else ("送给吴大爷" if "old_popsicle" in state.gifts else "还在包里")
	var lines := [
		"接话　%s　　　　三吨钢卷　已送回" % flavor,
		"冰棍　%s　　　　绿桶　%s" % [ice,outcome],
		"背包　破铁锹　·　蛇皮袋异能" + ("　·　钢块 ×1" if state.items.has("steel_chunk") else ""),
		"送礼　老冰棍 ×%d　钢块 ×%d" % [state.gifts.count("old_popsicle"),state.gifts.count("steel_chunk")],
		"村里口碑  %d　　吴大爷好感  %d　　「%s」" % [state.reputation,state.affinity,state.title]
	]
	for i in lines.size():
		var row := Label.new()
		row.text = lines[i]
		row.position = Vector2(0,i*43)
		row.add_theme_font_override("font",face)
		row.add_theme_font_size_override("font_size",21 if i == 4 else 19)
		row.add_theme_color_override("font_color",Color("ae4329") if i == 4 else Color("203c39"))
		add_child(row)
