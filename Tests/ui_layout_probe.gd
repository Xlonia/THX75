extends Node
## =============================================================
## ui_layout_probe —— m199 编辑器整体布局真机取证（带窗口+全树几何转储+截图）
## 背景：作者反馈"非最大化窗口预览没法完成/顶部底部空间浪费/时间轴最小高度
## 过多有空缺/右坞显示不全/预览不同步缩放"——布局问题不许猜：按真实窗口尺寸把每个
## Control 的全局矩形/最小尺寸/尺寸旗标全部落盘，再对截图逐项核对。
## 挂载方式=真实独立进程同款（编辑器 Control 直挂根 Window——_in_window_mode 成立）。
## 环境变量：
##   THX_LP_SIZES=1152x648,1600x950   窗口尺寸序列（缺省 1152x648）
##   THX_LP_TAG=m199                   输出文件名标签
## 输出：%TEMP%/thx_shots/<tag>_<phase>.png（含时间轴放大裁剪）与 <tag>_geom.txt
## 带窗口跑：Godot_console.exe --path . res://Tests/ui_layout_probe.tscn
## =============================================================
var _ed: Control = null
var _lines: PackedStringArray = []
var _dir := ""
var _tag := "m199"

func _ready() -> void:
	var env_dir := OS.get_environment("THX_LP_DIR").strip_edges()
	_dir = ProjectSettings.globalize_path(env_dir) if env_dir != "" else (OS.get_environment("TEMP").replace("\\", "/").rstrip("/") + "/thx_shots")
	DirAccess.make_dir_recursive_absolute(_dir)
	_tag = OS.get_environment("THX_LP_TAG")
	if _tag == "":
		_tag = "m199"
	var sizes: Array = []
	for s in OS.get_environment("THX_LP_SIZES").split(",", false):
		var wh: PackedStringArray = s.strip_edges().split("x")
		if wh.size() == 2:
			sizes.append(Vector2i(wh[0].to_int(), wh[1].to_int()))
	if sizes.is_empty():
		sizes.append(Vector2i(1152, 648))
	var ed_cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	_ed = ed_cls.new()
	_ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child.call_deferred(_ed)
	await get_tree().process_frame
	await get_tree().process_frame
	get_window().min_size = Vector2i(1024, 600)
	get_window().size = sizes[0]
	await _frames(6)
	## —— 作者数据形态（新建章→MarisaA 出场+角色片段+弹幕片段+运动）——
	_ed._on_ws_selected("clip")
	await _frames(3)
	_ed._ch_rows = [{
		"id": "ch_new", "name": "新章", "order": "1",
		"entrance_clips": "cl_vis@0", "chars": "MarisaA:0:-1:100,200:stay",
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
	_ed._tl_canvas.set_rows(_ed._ch_rows)
	await _frames(3)
	## —— 阶段 0：角色工作区·位置页（右坞=切换钮+角色运动——顶栏切换按钮的迁入目的地）——
	_ed._on_ws_selected("chara")
	if _ed._pages.has("firemap"):
		_ed._ws_pick("firemap")
	await _frames(4)
	await _dump("phase0_chara_firemap_%dx%d" % [get_window().size.x, get_window().size.y])
	## —— 阶段 1：关卡剪辑·关卡态（节点图）——
	_ed._on_ws_selected("clip")
	await _frames(4)
	await _dump("phase1_chain_%dx%d" % [get_window().size.x, get_window().size.y])
	## —— 阶段 2：进章节剪辑（预览态）——
	_ed._tl_canvas.set_edit_mode(0)
	_ed._clip_set_mode("edit")
	for f in range(0, 91):
		_ed._tl_canvas.set_playhead(f)
	_ed._tl_canvas.playhead_moved.emit(90)
	await _frames(4)
	_print_fit("phase2_edit_%dx%d" % [get_window().size.x, get_window().size.y])
	await _dump("phase2_edit_%dx%d" % [get_window().size.x, get_window().size.y])
	## —— 阶段 2z：预览 1:1（内容超视口=滚动条·叠层须同拍重绘）+ 回适配 ——
	_ed._cp_canvas.zoom_100()
	await _frames(4)
	_print_fit("phase2z_zoom100")
	await _dump("phase2z_zoom100_%dx%d" % [get_window().size.x, get_window().size.y])
	_ed._cp_canvas.zoom_fit()
	await _frames(4)
	_print_fit("phase2zf_zoomfit")
	## —— 阶段 2p：播放中（播放头红线=仅播放中可见·止于轨道末行）——
	_ed._tl_canvas.head_visible = true
	_ed._tl_canvas.queue_redraw()
	await _frames(2)
	await _dump("phase2p_playing_%dx%d" % [get_window().size.x, get_window().size.y])
	_ed._tl_canvas.head_visible = false
	## —— 阶段 2r：右坞五页逐页（标签头全显·长标签换行不撑宽右坞）——
	for ti in _ed._clip_dock_tabs.get_tab_count():
		_ed._clip_dock_tabs.current_tab = ti
		await _frames(3)
		var rd: Control = _ed._shell_v2.right_dock()
		var dk: Node = rd
		for k in 3:
			dk = dk.get_parent()
		print("UILAYOUT_RTAB tab=%d dock_w=%.0f inner=%s inner_min=%s" % [
			ti, (dk as Control).size.x, str(rd.size), str(rd.get_combined_minimum_size())])
		if ti == 1 or ti == 2 or ti == 4:
			await _dump("phase2r_tab%d_%dx%d" % [ti, get_window().size.x, get_window().size.y])
	_ed._clip_dock_tabs.current_tab = 0
	## —— 阶段 2m：多行场景（四角色——行数驱动的坞高）——
	_ed._ch_rows[0]["chars"] = "MarisaA:0:-1:100,200:stay;ReimuA:0:-1:200,100:stay;SuikaA:0:-1:300,200:stay;SanaeA:0:-1:200,300:stay"
	_ed._tl_canvas.set_rows(_ed._ch_rows)
	_ed._cp_refresh()
	await _frames(3)
	_print_fit("phase2m_rows7")
	await _dump("phase2m_rows_%dx%d" % [get_window().size.x, get_window().size.y])
	## —— 阶段 2d：把底坞拖到可拖缩下限（模拟用户拖分割条——时间轴坞内滚动·高度让给预览）——
	_ed._shell_v2.main_split().split_offset = -(ed_tl_floor_dock())
	await _frames(4)
	_print_fit("phase2d_shrunk")
	await _dump("phase2d_shrunk_%dx%d" % [get_window().size.x, get_window().size.y])
	_ed._shell_v2._apply_bottom_fit() ## 回贴合
	_ed._ch_rows[0]["chars"] = "MarisaA:0:-1:100,200:stay"
	_ed._tl_canvas.set_rows(_ed._ch_rows)
	_ed._cp_refresh()
	## —— 阶段 2h：指引窗（撤掉的界面字幕收录于此——双击"/"）——
	_ed._open_help_panel()
	await _frames(3)
	await _dump("phase2h_help_%dx%d" % [get_window().size.x, get_window().size.y])
	_ed._open_help_panel() ## 再呼=关（同款切换语义）
	## —— 阶段 4：其余工作区过一遍（底栏并入/底坞贴合内容的回归面）——
	for ws4 in ["danmaku", "logic", "field", "chara"]:
		_ed._on_ws_selected(ws4)
		await _frames(4)
		await _dump("phase4_%s_%dx%d" % [ws4, get_window().size.x, get_window().size.y])
	_ed._on_ws_selected("clip")
	_ed._clip_set_mode("edit")
	await _frames(4)
	## —— 阶段 3：窗口缩放同步取证（预览态下改窗口尺寸→_px 是否跟随）——
	for i in range(1, sizes.size()):
		get_window().size = sizes[i]
		await _frames(6)
		_print_fit("phase3_resize_%dx%d" % [get_window().size.x, get_window().size.y])
		await _dump("phase3_resize_%dx%d" % [get_window().size.x, get_window().size.y])
	var f_out := FileAccess.open(_dir + "/" + _tag + "_geom.txt", FileAccess.WRITE)
	if f_out != null:
		f_out.store_string("\n".join(_lines))
		f_out.close()
	print("UILAYOUT_DONE dir=%s lines=%d" % [_dir, _lines.size()])
	GameGlobals.mod_events.erase("vis_ev")
	var kept: Array = []
	for c in GameGlobals.editor_clips:
		if str(c.clip_name) != "cl_vis":
			kept.append(c)
	GameGlobals.editor_clips = kept
	get_tree().quit()

func ed_tl_floor_dock() -> float:
	return _ed._tl_canvas.base_floor_h() + 39.0

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _print_fit(label: String) -> void:
	var cp: Control = _ed._cp_canvas
	var sc: ScrollContainer = _ed._cp_scroll
	print("UILAYOUT_FIT %s win=%s scroll=%s px=%.4f fit_mode=%s vp_h=%.1f cp_size=%s cp_grect=%s org=%s field_px=%.1f" % [
		label, str(get_window().size), str(sc.size if sc != null else Vector2(-1, -1)), float(cp._px), str(cp.fit_mode),
		float(cp._fit_vp_h), str(cp.size), str(cp.get_global_rect()), str(cp._org), 400.0 * float(cp._px)])
	var tl: Control = _ed._tl_canvas
	var vs: VSplitContainer = _ed._shell_v2.main_split()
	var dk: Node = _ed._shell_v2.bottom_dock()
	for k in 2:
		dk = dk.get_parent()
	print("UILAYOUT_TL %s tl_grect=%s tl_min=%s tl_h=%.0f scroll_min=%s dock=%s vsplit_h=%.0f split_offset=%.0f head=%s play_btn='%s'" % [
		label, str(tl.get_global_rect()), str(tl.get_combined_minimum_size()), tl.size.y,
		str(_ed._tl_scroll.custom_minimum_size if _ed._tl_scroll != null else Vector2(-1, -1)),
		str((dk as Control).get_global_rect()), vs.size.y, vs.split_offset, str(tl.head_visible), str(_ed._tl_play_btn.text)])

func _dump(label: String) -> void:
	_lines.append("==== %s win=%s ====" % [label, str(get_window().size)])
	_lines.append("FIT px=%.4f fit=%s vp_h=%.1f scroll=%s cp_grect=%s" % [
		float(_ed._cp_canvas._px), str(_ed._cp_canvas.fit_mode), float(_ed._cp_canvas._fit_vp_h),
		str(_ed._cp_scroll.size if _ed._cp_scroll != null else Vector2(-1, -1)), str(_ed._cp_canvas.get_global_rect())])
	var chain: PackedStringArray = []
	var n: Node = _ed._tl_canvas
	while n != null:
		chain.append("%s@%s" % [n.get_class(), str((n as Control).get_global_rect()) if n is Control else "-"])
		n = n.get_parent()
	_lines.append("TL_CHAIN " + " <- ".join(chain))
	_walk(get_window(), 0)
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [_dir, _tag, label])
	## 放大裁剪（左下：时间轴首列+播放头全程——红线越界取证）
	var tl: Control = _ed._tl_canvas
	if tl != null and tl.is_visible_in_tree():
		var cy: int = maxi(int(tl.global_position.y) - 34, 0)
		var ch2: int = mini(img.get_height() - cy, 330)
		var crop: Image = img.get_region(Rect2i(Vector2i(0, cy), Vector2i(620, ch2)))
		crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
		crop.save_png("%s/%s_%s_crop_tl.png" % [_dir, _tag, label])
	## 放大裁剪（中央画布——叠层同步缩放取证：1:1 时网格间距应=50px）
	var cp2: Control = _ed._cp_canvas
	if cp2 != null and cp2.is_visible_in_tree() and cp2.size.x > 20.0 and cp2.size.y > 20.0:
		var cr: Rect2i = Rect2i(Vector2i(cp2.global_position), Vector2i(cp2.size))
		cr = cr.intersection(Rect2i(Vector2i.ZERO, Vector2i(img.get_width(), img.get_height())))
		if cr.size.x > 8 and cr.size.y > 8:
			var cc: Image = img.get_region(cr)
			cc.save_png("%s/%s_%s_crop_cp.png" % [_dir, _tag, label])
	print("UILAYOUT_SHOT %s img=%dx%d tl_grect=%s" % [label, img.get_width(), img.get_height(), str(tl.get_global_rect()) if tl != null else "-"])

func _walk(n: Node, depth: int) -> void:
	if depth > 16:
		return
	if n is Control:
		var c := n as Control
		if not c.is_visible_in_tree():
			return
		var sf: String = ""
		if c.size_flags_horizontal & Control.SIZE_EXPAND:
			sf += "Hx"
		else:
			sf += "H-"
		if c.size_flags_vertical & Control.SIZE_EXPAND:
			sf += "Vx"
		else:
			sf += "V-"
		var extra: String = ""
		if n is Label:
			extra = " text='" + (n as Label).text.substr(0, 28) + "'"
		elif n is Button:
			extra = " text='" + (n as Button).text.substr(0, 20) + "'"
		elif n is ScrollContainer:
			extra = " hbar=%s vbar=%s" % [str((n as ScrollContainer).get_h_scroll_bar().visible), str((n as ScrollContainer).get_v_scroll_bar().visible)]
		_lines.append("%s%s[%s] %s rect=%s min=%s %s%s" % ["  ".repeat(depth), n.get_class(), n.name,
			"VIS" if c.is_visible_in_tree() else "hid", str(c.get_global_rect()), str(c.get_combined_minimum_size()), sf, extra])
	for ch in n.get_children():
		_walk(ch, depth + 1)
