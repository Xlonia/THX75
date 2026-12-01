# -*- coding: utf-8 -*-
"""m154a —— A3 弹幕 ws 最终布局（Penpot m124 批复 1+2+3 × m152 对换合并稿）+ A2 播放头锚定
A3（作者确认·Penpot 优先）：
  中央=HSplit〔参数面板 tabs+使用者（主编辑位·m152）｜弹幕显示预览+右下角操作条
  （预览画布尺寸·m124 批复1；播放/连播/清=预览区右下角·批复3）〕
  底坞=弹幕事件列表+符卡列表（中部面板下沉·m152）+表达式速查框（下坞右侧·批复2）
A2（v2 意见区 0116dea6c9b4 作者模型）：
  锚点（楔形旗）=播放起点｜播放头=当前时刻｜空格=从锚点播放/暂停（暂停移除播放头
  锚点不动）｜⏹停止=移除播放头+锚点回开头｜播放坞（顶部带）点击=锚点+播放头齐动
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

# ============ ① _refresh_list 判空（_list 迁底坞后成员可能未建） ============
t = io.open(ED, encoding='utf-8').read()
old = '''func _refresh_list() -> void:
	_list.clear()'''
assert old in t, 'refresh_list anchor'
t = t.replace(old, '''func _refresh_list() -> void:
	if _list == null:
		return ## 【m154 A3】_list 迁底坞（坞分支懒建）——未建时静默
	_list.clear()''')

# ============ ② 中央重构：HSplit〔参数｜预览+右下角操作条〕 ============
old = '''func _build_danmaku_page() -> HSplitContainer:
	var split := HSplitContainer.new()
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(250, 0)
	split.add_child(left)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(func(i): _select(i))
	left.add_child(_list)
	var lbtns := HBoxContainer.new()
	left.add_child(lbtns)
	for t in ["新增", "重命名", "复制", "删除", "检查"]:
		var b := Button.new()
		b.text = t
		b.pressed.connect(_on_list_btn.bind(t))
		lbtns.add_child(b)
	_tabs = TabContainer.new()
	split.add_child(_tabs)
	## 【m152 主次对换（作者 1201 三轮令）】中央=参数面板（通用参数/弹幕表达/使用者
	## ——弹幕编辑主位）；底坞=弹幕显示预览（次位，_mount_ws_docks 装载）。
	## _select 刷新链引用透明（_tabs/_dm_preview_holder 成员不变）。
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(mid)
	var prow := HBoxContainer.new()
	prow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prow.add_theme_constant_override("separation", 8)
	mid.add_child(prow)
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prow.add_child(_tabs)
	prow.add_child(_build_event_users_panel())
	_dm_preview_holder = ScrollContainer.new()
	_dm_preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dm_preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dm_preview_holder.custom_minimum_size = Vector2(0, 140) ## 底坞 150px 内可见（VSplit 可拖高）
	_dm_preview_wrap = VBoxContainer.new()
	_dm_preview_holder.add_child(_dm_preview_wrap)
	return split'''
assert old in t, 'danmaku page anchor'
new = '''func _build_danmaku_page() -> HSplitContainer:
	## 【m154 A3 最终布局（Penpot m124 批复×m152 对换合并稿·作者确认）】
	## 中央=HSplit〔参数面板（通用参数/弹幕表达/使用者=主编辑位·m152）｜
	## 弹幕显示预览+右下角操作条（预览画布尺寸·批复1；播放操作右下角·批复3）〕
	## 底坞=弹幕事件列表+符卡列表（中部面板下沉·m152）+表达式速查框（下坞右侧·批复2）
	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pside := VBoxContainer.new()
	pside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pside.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(pside)
	var prow := HBoxContainer.new()
	prow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prow.add_theme_constant_override("separation", 8)
	pside.add_child(prow)
	_tabs = TabContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prow.add_child(_tabs)
	prow.add_child(_build_event_users_panel())
	var pvside := VBoxContainer.new()
	pvside.custom_minimum_size = Vector2(360, 0)
	split.add_child(pvside)
	_dm_preview_holder = ScrollContainer.new()
	_dm_preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dm_preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pvside.add_child(_dm_preview_holder)
	_dm_preview_wrap = VBoxContainer.new()
	_dm_preview_holder.add_child(_dm_preview_wrap)
	## 右下角操作条（批复3：播放/Z循环/切帧操作在中央预览区右下角）
	var pvops := HBoxContainer.new()
	pvops.alignment = BoxContainer.ALIGNMENT_END
	pvops.add_theme_constant_override("separation", 4)
	pvside.add_child(pvops)
	var fireb := Button.new()
	fireb.text = "▶ 发射"
	fireb.focus_mode = Control.FOCUS_NONE
	fireb.pressed.connect(_pv_fire)
	pvops.add_child(fireb)
	var clipb := Button.new()
	clipb.text = "▶▶ 片段连播"
	clipb.focus_mode = Control.FOCUS_NONE
	clipb.pressed.connect(_pv_clip_play)
	pvops.add_child(clipb)
	var clrb := Button.new()
	clrb.text = "⏹ 清预览"
	clrb.focus_mode = Control.FOCUS_NONE
	clrb.pressed.connect(_pv_clear)
	pvops.add_child(clrb)
	pvops.add_child(_shell_cls_v2.make_label("Z=按住循环发射", true, 10))
	return split

## —— 中央预览操作（浮窗 stage 联动——真实发射链）——
func _pv_stage() -> Variant:
	if _preview_window != null and is_instance_valid(_preview_window) and _preview_window.get_child_count() > 0:
		return _preview_window.get_child(0)
	return null

func _pv_fire() -> void:
	var st: Variant = _pv_stage()
	if st == null:
		_open_preview_window()
		st = _pv_stage()
	if st != null and st.has_method("fire_once"):
		st.fire_once()
		_set_status("已发射 %s（预览浮窗·Z 按住循环）" % events[selected_idx].event_name if selected_idx >= 0 and selected_idx < events.size() else "已发射（预览浮窗）")

func _pv_clip_play() -> void:
	var st: Variant = _pv_stage()
	if st == null:
		_open_preview_window()
		st = _pv_stage()
	if st == null:
		return
	## 播放头所在片段优先（剪辑联动）；无则首个工作集片段
	var cd: Variant = null
	if _tl_canvas != null:
		for ch in _ch_rows:
			for seg in str(ch.get("entrance_clips", "")).split(";", false):
				var at := seg.find("@")
				var nm := seg.substr(0, at) if at >= 0 else seg
				var tk := seg.substr(at + 1).to_int() if at >= 0 else 0
				if _tl_canvas.playhead_frame >= tk and _tl_canvas.playhead_frame < tk + int(_clip_lengths_map().get(nm, 100)):
					for c in GameGlobals.editor_clips:
						if str(c.clip_name) == nm:
							cd = c
					break
			if cd != null:
				break
	if cd == null and not GameGlobals.editor_clips.is_empty():
		cd = GameGlobals.editor_clips[0]
	if cd == null:
		_set_status("片段连播：工作集无片段")
		return
	st.set_clip(cd)
	st._play_clip(cd) ## 【m154】片段连播（内部逐 tick 发射链）
	_set_status("片段连播：%s（预览浮窗）" % cd.clip_name)

func _pv_clear() -> void:
	var st: Variant = _pv_stage()
	if st != null and selected_idx >= 0 and selected_idx < events.size():
		st.set_event(events[selected_idx])
		_set_status("预览已清屏")'''
t = t.replace(old, new)

# ============ ③ 底坞：事件列表+符卡列表+表达式速查（中部面板下沉） ============
old = '''			"danmaku":
				## 【m152 主次对换（作者令）】底坞=弹幕显示预览（次位——m132 板03
				## 对换反向）；中央=参数面板+使用者（_build_danmaku_page 已装）；右坞=色板
				var brow := VBoxContainer.new()
				brow.size_flags_vertical = Control.SIZE_EXPAND_FILL
				_dm_preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
				brow.add_child(_dm_preview_holder)
				brow.add_child(_shell_cls_v2.make_label("弹幕显示预览（按住 Z 发射）——拖分割条加高；参数面板在中央（主位）", true, 10))
				_ws_dock_cache["danmaku"] = {"right": _build_palette_panel(), "bottom": brow}'''
assert old in t, 'danmaku dock anchor'
new = '''			"danmaku":
				## 【m154 A3】底坞=弹幕事件列表+符卡列表（中部面板下沉·m152 语义）
				## +表达式速查框（下坞右侧·m124 批复2）；中央=参数+预览（见 _build_danmaku_page）
				_ws_dock_cache["danmaku"] = {"right": _build_palette_panel(), "bottom": _build_dm_dock_bottom()}'''
t = t.replace(old, new)

# ============ ④ _build_dm_dock_bottom + 表达式速查 ============
old = '''func _pv_stage() -> Variant:'''
assert old in t
new = '''func _build_dm_dock_bottom() -> Control:
	var brow := HBoxContainer.new()
	brow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brow.add_theme_constant_override("separation", 10)
	## 事件列表（中央面板下沉——_list 成员引用透明）
	var evbox := VBoxContainer.new()
	evbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(evbox)
	evbox.add_child(_shell_cls_v2.make_label("弹幕事件（双击/点选=中央参数面板联动）", true, 10))
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(func(i): _select(i))
	evbox.add_child(_list)
	var lbtns := HBoxContainer.new()
	evbox.add_child(lbtns)
	for t2 in ["新增", "重命名", "复制", "删除", "检查"]:
		var b := Button.new()
		b.text = t2
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_list_btn.bind(t2))
		lbtns.add_child(b)
	## 符卡列表
	var spbox := VBoxContainer.new()
	spbox.custom_minimum_size = Vector2(220, 0)
	brow.add_child(spbox)
	spbox.add_child(_shell_cls_v2.make_label("符卡", true, 10))
	var spl := ItemList.new()
	spl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for sp in GameGlobals.editor_spells:
		spl.add_item(str(sp.name) if "name" in sp else str(sp))
	spl.item_activated.connect(func(i: int):
		if i < GameGlobals.editor_spells.size():
			_on_ws_selected("danmaku")
			_ws_pick("spell"))
	spbox.add_child(spl)
	## 表达式速查框（下坞右侧·批复2——真实编译校验）
	var exbox := VBoxContainer.new()
	exbox.custom_minimum_size = Vector2(240, 0)
	brow.add_child(exbox)
	exbox.add_child(_shell_cls_v2.make_label("表达式速查（下坞右侧·批复2）", true, 10))
	var exle := LineEdit.new()
	exle.placeholder_text = "输入表达式回车校验（如 sin(t)*80）"
	exbox.add_child(exle)
	var exl := Label.new()
	exl.text = "（等待输入）"
	exl.add_theme_font_size_override("font_size", 11)
	exbox.add_child(exl)
	exle.text_submitted.connect(func(t3: String): exl.text = _expr_check(t3))
	return brow

func _expr_check(text: String) -> String:
	## 轻校验：Godot Expression 解析（t 可用——与弹幕表达式回退路径同源）
	var ex := Expression.new()
	var err := ex.parse(text, ["t"])
	if err == OK:
		return "✓ 语法成立（t=帧时刻）"
	return "✗ " + str(ex.get_error_text())

func _pv_stage() -> Variant:'''
t = t.replace(old, new, 1)

# ============ ⑤ A2：space 锚定播放（_input）+▶ 锚定版+⏹ ============
old = '''func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \\
			and event.keycode == KEY_S and (event.ctrl_pressed or event.command_pressed):
		get_viewport().set_input_as_handled()
		_save_flow(event.shift_pressed)'''
assert old in t, 'input anchor'
new = old + '''
	## 【m154 A2 作者模型】空格=从锚点播放/暂停（剪辑/关卡 ws；输入态让路——双击"/"同款豁免）
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		var fo: Control = get_viewport().gui_get_focus_owner()
		if not (fo is LineEdit or fo is TextEdit) and (_ws_current == "clip" or _ws_current == "chapter"):
			get_viewport().set_input_as_handled()
			_tl_toggle_play()'''
t = t.replace(old, new)
# ▶ 锚定版 + ⏹
old = '''func _tl_toggle_play() -> void:
	_tl_playing = not _tl_playing
	if _tl_play_btn != null:
		_tl_play_btn.text = "⏸" if _tl_playing else "▶"
	var st := "已暂停"
	if _tl_playing:
		st = "中——播放头逐帧推进"
	var lp := ""
	if _tl_loop:
		lp = "｜Z 循环=开"
	_set_status("播放%s（tick=帧 60fps%s）" % [st, lp])'''
assert old in t, 'toggle anchor'
new = '''func _tl_toggle_play() -> void:
	## 【m154 A2 作者模型】空格语义：从锚点播放/暂停——暂停移除播放头（锚点不动）
	_tl_playing = not _tl_playing
	if _tl_playing and _tl_canvas != null:
		_tl_canvas.head_visible = true
		_tl_canvas.set_playhead(_tl_canvas.anchor_frame) ## 从锚点起播
	if (not _tl_playing) and _tl_canvas != null:
		_tl_canvas.head_visible = false ## 暂停=移除播放头（锚点不动）
	if _tl_play_btn != null:
		_tl_play_btn.text = "⏸" if _tl_playing else "▶"
	var st := "已暂停（播放头移除·锚点 tick %d）" % (_tl_canvas.anchor_frame if _tl_canvas != null else 0)
	if _tl_playing:
		st = "中——从锚点 tick %d 推进" % (_tl_canvas.anchor_frame if _tl_canvas != null else 0)
	var lp := ""
	if _tl_loop:
		lp = "｜Z 循环=开"
	_set_status("播放%s（tick=帧 60fps%s·空格=播放/暂停）" % [st, lp])

func _tl_stop() -> void:
	## 【m154 A2】停止=移除播放头+锚点回开头
	_tl_playing = false
	if _tl_canvas != null:
		_tl_canvas.head_visible = false
		_tl_canvas.set_anchor(0)
		_tl_canvas.set_playhead(0)
	if _tl_play_btn != null:
		_tl_play_btn.text = "▶"
	_set_status("已停止（锚点回开头）")'''
t = t.replace(old, new)
old = '''	var play_b := Button.new()
	play_b.text = "▶"
	play_b.focus_mode = Control.FOCUS_NONE
	play_b.pressed.connect(_tl_toggle_play)
	play.add_child(play_b)
	_tl_play_btn = play_b'''
assert old in t, 'play btn anchor'
t = t.replace(old, old + '''
	var stopb := Button.new()
	stopb.text = "⏹"
	stopb.focus_mode = Control.FOCUS_NONE
	stopb.pressed.connect(_tl_stop) ## 【m154 A2】停止=播放头移除+锚点回开头
	play.add_child(stopb)''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor A3+A2 ok')

# ============ ⑥ timeline_canvas：锚点旗+head_visible+播放坞双写 ============
t = io.open(TC, encoding='utf-8').read()
old = 'var playhead_frame := 0'
assert old in t
t = t.replace(old, '''var playhead_frame := 0
var anchor_frame := 0 ## 【m154 A2】锚点=播放起点（楔形旗——标签旗同语言）
var head_visible := true ## 暂停=播放头移除（锚点不动）''')
old = '''func set_playhead(f: int) -> void:'''
assert old in t
t = t.replace(old, '''func set_anchor(f: int) -> void:
	anchor_frame = maxi(f, 0)
	queue_redraw()

func set_playhead(f: int) -> void:''')
# 绘制：锚点楔形旗+播放头 head_visible 门（精确锚点——regex 挖块风险弃用）
old = '''	## 播放头（红竖线+倒三角——可拖）
	var hx := playhead_frame * px_per_frame
	draw_line(Vector2(hx, 4), Vector2(hx, size.y), C_ACCENT, 1.5)
	draw_colored_polygon(PackedVector2Array([Vector2(hx - 6, 4), Vector2(hx + 6, 4), Vector2(hx, 14)]), C_ACCENT)
	draw_string(ThemeDB.fallback_font, Vector2(hx + 8, 24), str(playhead_frame), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, C_ACCENT)'''
assert old in t, 'draw head anchor'
t = t.replace(old, '''	## 锚点（楔形旗——播放起点·A2 作者模型）
	var ax := anchor_frame * px_per_frame
	draw_line(Vector2(ax, 2), Vector2(ax, size.y), Color(C_ACCENT2, 0.4), 1.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(ax, 2), Vector2(ax + 16, 8), Vector2(ax, 14)]), C_ACCENT2)
	## 播放头（红竖线+倒三角——当前时刻；暂停=移除·A2）
	if head_visible:
		var hx := playhead_frame * px_per_frame
		draw_line(Vector2(hx, 4), Vector2(hx, size.y), C_ACCENT, 1.5)
		draw_colored_polygon(PackedVector2Array([Vector2(hx - 6, 4), Vector2(hx + 6, 4), Vector2(hx, 14)]), C_ACCENT)
		draw_string(ThemeDB.fallback_font, Vector2(hx + 8, 24), str(playhead_frame), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, C_ACCENT)''')
# 播放坞点击=锚点+播放头双写
old = '''			## 【m150 双重定位①】顶部 ±8px 条带左键=定位播放头（点击处 tick）
			if mb.position.y <= 14.0 and absf(mb.position.x - playhead_frame * px_per_frame) <= 8.0:
				set_playhead(int(mb.position.x / px_per_frame))
				playhead_moved.emit(playhead_frame)'''
assert old in t, 'dock click anchor'
t = t.replace(old, '''			## 【m154 A2】播放坞（顶部带）点击=锚点+播放头齐动（作者："点击时间轴的播放坞时，
			## 同时移动锚点和播放头"）
			if mb.position.y <= 14.0 and absf(mb.position.x - playhead_frame * px_per_frame) <= 8.0:
				var nf3 := maxi(int(mb.position.x / px_per_frame), 0)
				set_anchor(nf3)
				set_playhead(nf3)
				playhead_moved.emit(playhead_frame)''')
io.open(TC, 'w', encoding='utf-8', newline='\n').write(t)
print('canvas anchor ok')
