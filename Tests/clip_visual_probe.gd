extends Node
## =============================================================
## clip_visual_probe —— m196 预览显示真机取证（带窗口+截图）
## 作者复现路径全模拟：新建章→拖入形态数据（chars MarisaA+chara_clips 弹幕
## 片段+moves phy）→左双进章（edit 态）→推进播放头至弹幕活跃帧→截图。
## 分水岭取证：VIS_SHOT 打印 bullets/chars 数据量+截图看渲染——
## 数据 0=数据层问题（快照/事件链）；数据>0 截图黑=渲染层问题（舞台/变换）。
## 带窗口跑：Godot_console.exe --path . res://Tests/clip_visual_probe.tscn（无 --headless）
## 截图输出：%TEMP%/thx_shots/_vis_*.png（m199 起不再落 res://Tests）
## =============================================================
## 【m199】取证截图落系统临时目录（res://Tests 内落图=仓库里堆未跟踪 png+.import 噪声）
func _shot(nm: String) -> String:
	var d: String = OS.get_environment("TEMP").replace("\\", "/").rstrip("/") + "/thx_shots"
	DirAccess.make_dir_recursive_absolute(d)
	return d + "/" + nm

func _ready() -> void:
	get_window().size = Vector2i(1600, 950) ## 【m198b】常规编辑器窗口规格（650 矮窗=中央区 210px 布局极限态）
	var ed: Control = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd") as GDScript).new()
	var wrapc := Control.new()
	wrapc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrapc)
	wrapc.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	## —— 进入关卡剪辑工作区（底坞时间轴懒建——作者真实路径第一步）——
	ed._on_ws_selected("clip")
	await get_tree().process_frame
	await get_tree().process_frame
	## —— 作者数据形态（与拖入写入等价的单元格字符串）——
	ed._ch_rows = [{
		"id": "ch_new", "name": "新章", "order": "1",
		"entrance_clips": "", "chars": "MarisaA:0:-1:100,200:stay",
		"chara_clips": "MarisaA:cl_vis@60",
		"background": "", "local_triggers": "", "globe_triggers": "",
		"moves": "MarisaA@0:phy(1.5,0,1)",
	}]
	var ev := DanmakuEventData.new()
	ev.event_name = "vis_ev"
	ev.speed = "2"
	GameGlobals.mod_events["vis_ev"] = ev
	var cd := ClipData.new()
	cd.clip_name = "cl_vis"
	cd.length_ticks = 20
	cd.end_tick = 20
	cd.ticks = {0: ["vis_ev"]}
	GameGlobals.editor_clips.append(cd)
	ed._tl_canvas.set_rows(ed._ch_rows)
	## —— 左双进章（节点图信号同款）+中央切 edit 态 ——
	ed._tl_canvas.set_edit_mode(0)
	ed._clip_set_mode("edit")
	## —— 推进播放头至弹幕活跃帧（cl_vis@60·片段 20tick=120 帧——f=90 弹在飞）——
	for f in range(1, 91):
		ed._tl_canvas.set_playhead(f)
		ed._tl_canvas.playhead_moved.emit(f)
	print("VIS_LOOP_END chars=%d bullets=%d" % [(ed._cp_canvas._frame_chars as Array).size(), (ed._cp_canvas._frame_bullets as Array).size()])
	print("VIS_CONN pm_connected=%s tl_id=%s tl_in_tree=%s tl_parent=%s" % [
		str(ed._tl_canvas.playhead_moved.is_connected(ed._cp_refresh)),
		str(ed._tl_canvas.get_instance_id()),
		str(ed._tl_canvas.is_inside_tree()),
		str(ed._tl_canvas.get_parent().get_class() if ed._tl_canvas.get_parent() != null else "null")])
	for conn in ed._tl_canvas.playhead_moved.get_connections():
		var cb: Callable = conn["callable"]
		print("VIS_CONN_OBJ obj=%s method=%s" % [str(cb.get_object()), str(cb.get_method())])
	## 对照实验：全同参数手动 set_state（与 _cp_refresh 传参逐字一致）
	ed._cp_canvas.set_state(ed._ch_rows, 90, ed._clip_lengths_map(), 0)
	print("VIS_MANUAL_SETSTATE chars=%d bullets=%d" % [(ed._cp_canvas._frame_chars as Array).size(), (ed._cp_canvas._frame_bullets as Array).size()])
	## 再跑一次真正的 _cp_refresh（emit 同款入口）
	ed._tl_canvas.playhead_moved.emit(90)
	print("VIS_REFRESH_AGAIN chars=%d bullets=%d" % [(ed._cp_canvas._frame_chars as Array).size(), (ed._cp_canvas._frame_bullets as Array).size()])
	await get_tree().process_frame
	await get_tree().process_frame
	## —— 取证：数据量+全窗截图+预览画布裁剪截图 ——
	var cp: Control = ed._cp_canvas
	## 断点打印：帧重建链中间量（数据层空产出定位）
	print("VIS_DBG rows_n=%d edit_row=%d mode=%s ch_chars='%s' ch_cclips='%s' lens_has=%s" % [
		(ed._ch_rows as Array).size(), int(cp.edit_row), ed._clip_mode,
		str((ed._ch_rows[0] as Dictionary).get("chars", "")), str((ed._ch_rows[0] as Dictionary).get("chara_clips", "")),
		str((ed._clip_lengths_map() as Dictionary).has("cl_vis"))])
	cp._rebuild_frame(90)
	print("VIS_DBG2 after_manual chars=%d bullets=%d" % [(cp._frame_chars as Array).size(), (cp._frame_bullets as Array).size()])
	var n_b: int = (cp._frame_bullets as Array).size()
	var n_c: int = (cp._frame_chars as Array).size()
	print("VIS_DATA bullets=%d chars=%d mode=%s cp_visible=%s cp_size=%s stage=%s stage_pos=%s stage_scale=%s" % [
		n_b, n_c, ed._clip_mode, str(cp.visible), str(cp.size),
		str(cp._stage != null), str(cp._stage.position if cp._stage != null else Vector2.ZERO),
		str(cp._stage.scale if cp._stage != null else Vector2.ZERO)])
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot("_vis_full.png"))
	print("VIS_SHOT saved full")
	## 【m198b 布局取证】画布全局矩形+各层尺寸/可见性+裁剪截图
	var sc: ScrollContainer = ed._cp_scroll
	print("VIS_LAY cp_grect=%s cp_size=%s scroll_size=%s cp_in_tree=%s cp_clip=%s box_size=%s" % [
		str(cp.get_global_rect()), str(cp.size), str(sc.size if sc != null else Vector2(-1, -1)),
		str(cp.is_inside_tree()), str(cp.clip_contents),
		str((cp.get_parent() as Control).size if cp.get_parent() is Control else Vector2(-1, -1))])
	var vis_chain := []
	var n: Node = cp
	while n != null and n is Control:
		vis_chain.append("%s:v=%s,s=%s" % [n.get_class(), str((n as Control).visible), str((n as Control).size)])
		n = n.get_parent()
	print("VIS_CHAIN ", " <- ".join(PackedStringArray(vis_chain)))
	var reg: Image = img.get_region(Rect2i(cp.get_global_rect()))
	reg.save_png(_shot("_vis_canvas.png"))
	print("VIS_SHOT saved canvas crop")
	## —— m197 三帧对照：弹幕群位置固定（发射帧冻结）+角色连续移动 ——
	for shot in [[70, "_vis_f70"], [90, "_vis_f90"], [110, "_vis_f110"]]:
		ed._cp_canvas.set_state(ed._ch_rows, int(shot[0]), ed._clip_lengths_map(), 0)
		await get_tree().process_frame
		var im2 := get_viewport().get_texture().get_image()
		im2.save_png(_shot("%s.png" % str(shot[1])))
		var cp2: Control = ed._cp_canvas
		var bpos := "none"
		if not (cp2._frame_bullets as Array).is_empty() and (cp2._frame_bullets[0] as Dictionary).has("pos"):
			bpos = str((cp2._frame_bullets[0] as Dictionary)["pos"])
		print("VIS_FRAME f=%d chars=%s bullets_n=%d b0=%s" % [int(shot[0]),
			str((cp2._frame_chars[0]["pos"] as Vector2) if not (cp2._frame_chars as Array).is_empty() else Vector2(-1, -1)),
			(cp2._frame_bullets as Array).size(), bpos])
	print("VIS_SHOT saved frames")
	GameGlobals.mod_events.erase("vis_ev")
	var kept: Array = []
	for c in GameGlobals.editor_clips:
		if str(c.clip_name) != "cl_vis":
			kept.append(c)
	GameGlobals.editor_clips = kept
	get_tree().quit()
