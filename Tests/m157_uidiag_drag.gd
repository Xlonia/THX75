extends Node
## m157_uidiag_drag —— 真实窗口拖动取证（作者环境差异排查：headless 直调 _gui_input
## 实时跟随正常，但作者实测不跟随——差异必在真实输入管线（命中测试/焦点/滚动容器）。
## 跑法：THX_UIDIAG_DRAG=1 godot --path . res://Tests/m157_uidiag_drag.tscn（真窗一闪自退）
## 产出：Tests/uidiag_drag.txt（每帧块 x 轨迹+命中诊断）

func _ready() -> void:
	var ed: Control = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd") as GDScript).new()
	var wrapc := Control.new()
	wrapc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrapc)
	wrapc.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_window().size = Vector2i(1280, 800)
	if ed._ch_rows.is_empty():
		ed._ch_rows = [{"id": "chapter_d", "name": "拖测章", "order": "1",
			"entrance_clips": "clip_1@20", "transition": "next"}]
	ed._on_ws_selected("clip")
	for i in 6:
		await get_tree().process_frame
	var tc: Control = ed._tl_canvas
	var lines: Array = []
	if tc == null or tc._clip_rects.is_empty():
		lines.append("!! canvas=%s rects=%d 取证失败" % [str(tc), 0 if tc == null else tc._clip_rects.size()])
	else:
		var cr: Dictionary = tc._clip_rects[0]
		var r: Rect2 = cr["rect"]
		var gp: Vector2 = tc.global_position + r.position + r.size / 2.0 ## 块中心全局坐标
		lines.append("块本地=%s 全局中心=%s ppf=%.2f" % [str(r.position), str(gp), tc.px_per_frame])
		## 真实输入管线注入：press→8 次 motion（每次 +2px）→release
		Input.warp_mouse(gp)
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = true
		mb.position = gp
		mb.global_position = gp
		Input.parse_input_event(mb)
		await get_tree().process_frame
		for k in 8:
			gp.x += 2.0
			Input.warp_mouse(gp)
			var mm := InputEventMouseMotion.new()
			mm.position = gp
			mm.global_position = gp
			Input.parse_input_event(mm)
			await get_tree().process_frame
			var cr2: Dictionary = tc._clip_rects[0]
			lines.append("motion %d: mouse_x=%.1f 块x=%.1f _clip_drag=%d" % [k, gp.x, (cr2["rect"] as Rect2).position.x, tc._clip_drag])
		var rel := InputEventMouseButton.new()
		rel.button_index = MOUSE_BUTTON_LEFT
		rel.pressed = false
		rel.position = gp
		rel.global_position = gp
		Input.parse_input_event(rel)
		await get_tree().process_frame
		var cr3: Dictionary = tc._clip_rects[0]
		lines.append("release: 块x=%.1f entrance=%s" % [(cr3["rect"] as Rect2).position.x,
			str(ed._ch_rows[0].get("entrance_clips", ""))])
	var f := FileAccess.open("res://Tests/uidiag_drag.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines))
		f.close()
	print("\n".join(lines))
	get_tree().quit()
