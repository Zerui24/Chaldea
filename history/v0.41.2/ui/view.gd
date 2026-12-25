extends "res://ui/workshop_dock.gd"

func _draw():
	if not app: return
	var mini = app.page != "battle" or app.s and app.s.mode in ["play", "aim", "pause", "inspect", "result", "report", "spin", "prize"]
	var filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if mini else CanvasItem.TEXTURE_FILTER_NEAREST
	if texture_filter != filter: texture_filter = filter
	reset_ui()
	stage_area.visible = false
	material_hover = {}
	material_hits.clear()
	if Lib.problem:
		draw_rect(FULL, INK)
		center("资源包不完整", 576, 154, 30, GOLD, SERIF)
		paragraph(Lib.problem, 576, 220, 800, 18, CREAM, 32, 6, 1)
		center("请将游戏压缩包全部解压，保留程序同目录下的 resources 文件夹。", 576, 430, 17, SOFT)
		button("exit", Rect2(480, 492, 192, 47), "关闭", 1)
		return
	if app.page != "battle":
		if not app.workshop.visible: backdrop()
		match app.page:
			_ when app.workshop.visible and app.page in app.workshop.SUBPAGES: workshop_dock()
			"home": home()
			"formation": formation()
			"stages": stages()
			"training": training()
			"guide": guide()
			"bench": bench()
			"grail": grail_store()
			"vinci": stone_store()
			"talents": tree_screen()
			"materials": storehouse()
			"combos": combo_sheet()
			"summon": summon_screen()
			"unseal": unseal()
			"batch": ten_results()
			"gallery": card_gallery()
			"showcase": display_editor()
			"card": card_screen()
			"codex": codex()
			"bestiary": bestiary()
	elif app.benchmark:
		benchmark_screen(app.benchmark)
	else:
		var s = app.s
		if s:
			match s.mode:
				"play", "aim": hud(s)
				"pause": pause_screen(s)
				"choose": choices(s)
				"inspect": inspect(s)
				"spin", "prize": show_bonus(s)
				"fusion": fusion(s)
				"result": results(s)
				"report": report(s)
			if app.pick_glow > 0 and s.mode == "play":
				prism_echo(app.pick_pos, app.pick_rank, clampf(1.0 - app.pick_glow / app.pick_duration, 0.0, 1.0))
	rows_end()
	if Profile.testing and app.page != "battle":
		panel(Rect2(8, 617, 88, 24), Color("67213bf2"), Color("ebb67a"), 5)
		center("测试档", 52, 629, 13, CREAM)
	if app.modal:
		reset_ui()
		if not (app.workshop.visible and app.modal == "detail"): curtain(0.71)
		match app.modal:
			"settings": settings()
			"testing": test_room()
			"controls": input_guide()
			"detail":
				if app.workshop.visible: dock_detail()
				else: detail()
			_: confirmation()
	if app.stats and not app.modal: txt(app.stats_text, 18, 626, 13, ICE, 0, BODY, 328, 3)
	if app.note and now < app.note_until:
		var w = clampf(text_width(app.note, 16) + 60, 218, 788)
		var in_shop = app.workshop.visible and not app.modal
		if in_shop: w = minf(w, 550)
		var at_pos = Vector2(331, 523) if in_shop else Vector2(576, 549)
		panel(Rect2(at_pos - Vector2(w * 0.5, 21), Vector2(w, 43)), Color("120d1efa"), BORDER, 8)
		center(app.note, at_pos.x, at_pos.y, 16, CREAM, BODY, w - 20)
