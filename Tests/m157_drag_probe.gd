extends Node
## m157_drag_probe —— 片段块拖动实时性取证（作者：拖动过程不跟随，松开才修改）
func _ready() -> void:
	var ed: Control = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd") as GDScript).new()
	var wrapc := Control.new()
	wrapc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrapc)
	wrapc.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().size = Vector2i(1280, 800)
	await get_tree().process_frame
	await get_tree().process_frame
	print("=== DRAG probe ===")
	if ed._ch_rows.is_empty():
		ed._ch_rows = [{"id": "chapter_d", "name": "拖测章", "order": "1",
			"entrance_clips": "clip_1@20;clip_1@80", "transition": "next"}] ## 播种双片段块
	ed._on_ws_selected("clip") ## 剪辑 ws（底坞时间轴）
	await get_tree().process_frame
	await get_tree().process_frame
	var tc: Control = ed._tl_canvas
	if tc == null:
		print("!! canvas null")
		get_tree().quit()
		return
	print("canvas size=%s rows=%d clip_rects=%d" % [tc.size, tc.rows.size(), tc._clip_rects.size()])
	if tc._clip_rects.is_empty():
		print("（无片段块——章节无 entrance_clips）")
		get_tree().quit()
		return
	var cr0: Dictionary = tc._clip_rects[0]
	var x0: float = (cr0["rect"] as Rect2).position.x
	var y0: float = (cr0["rect"] as Rect2).position.y
	## 模拟 press+motion（拖 5 帧）——量块是否实时跟随
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(x0 + 5, y0 + 5)
	tc._gui_input(press)
	var mot := InputEventMouseMotion.new()
	mot.position = Vector2(x0 + 5 + 5 * tc.px_per_frame, y0 + 5) ## 拖 5 帧
	tc._gui_input(mot)
	await get_tree().process_frame
	var cr1: Dictionary = tc._clip_rects[0]
	var x1: float = (cr1["rect"] as Rect2).position.x
	print("drag 中：块 x %.1f → %.1f（Δ=%.1f 应≈%.1f=实时跟随）" % [x0, x1, x1 - x0, 5 * tc.px_per_frame])
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT
	rel.pressed = false
	rel.position = mot.position
	tc._gui_input(rel)
	await get_tree().process_frame
	var cr2: Dictionary = tc._clip_rects[0]
	print("release 后：块 x=%.1f rows tick 写回=%s" % [(cr2["rect"] as Rect2).position.x,
		str(ed._ch_rows[int(cr0["ri"])].get("entrance_clips", "")).substr(0, 60)])
	print("=== END ===")
	get_tree().quit()
