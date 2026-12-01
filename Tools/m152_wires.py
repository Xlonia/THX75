# -*- coding: utf-8 -*-
"""m152_wires —— 纠偏批（作者 1201 三轮反馈）
① 【m148 失误纠正·作者令"一定要纠正回来"】恢复时间轴音乐轨（金条+AB 拖柄竖线）
   +章节检查器 enemypcs 字段——作者原意 #8=关卡界面中部恶性文本输入框堆叠（严重）
   而非音乐轨/enemypcs 数据本身多余；#9/#10=章节内容不可交关卡设置配置（致命）。
② 音乐条目结尾拖动改播放时长（#6 追加：拖动结尾调整播放时长）——music_dur 列
   （chapters 表尾追加兼容；缺省=条到章末）
③ 弹幕 ws 主次对换（作者令）：中央=通用参数/弹幕表达/使用者（主位）⇄ 底坞=弹幕
   显示预览（次位）——m132 板03 对换反向
④ 使用者面板条目带元数据+双击跳转角色工作区（重定向=片段/角色绑定·口径作者确认；
   完整重定向操作随自检批深化）
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

# ============ ① timeline_canvas：恢复音乐轨+结尾拖动 ============
t = io.open(TC, encoding='utf-8').read()
old = 'const LANES := ["角色", "片段", "背景", "触发器"] ## 【m148 验收#8】音乐轨移除（作者裁定多余——音乐走章节属性）'
assert old in t, 'lanes anchor'
t = t.replace(old, '''const LANES := ["角色", "片段", "音乐", "背景", "触发器"] ## 【m152 纠偏恢复】m148 误删——作者原意 #8=恶性输入框堆叠而非音乐轨数据''')

old = '''		## 背景轨（ogv/png 章内整条）——【m148 验收#8】音乐轨已移除
		var ly3 := _lane_y(2)'''
assert old in t, 'bg lane anchor'
t = t.replace(old, '''		## 音乐轨（金条+♪名+AB 竖线）——【m152 纠偏恢复】结尾拖柄=改播放时长
		var ly2 := _lane_y(2)
		var mtrack := str(row.get("music_track", ""))
		if mtrack != "":
			var mdur_s := str(row.get("music_dur", ""))
			var mdur := -1
			if mdur_s != "" and mdur_s.is_valid_int():
				mdur = mdur_s.to_int()
			var mus_w := (x1 - x0) if mdur < 0 else maxf(mdur * px_per_frame, 12.0)
			var mrect := Rect2(x0, ly2 + 3, mus_w, _lane_h - 6)
			draw_rect(mrect, C_MUS_BG)
			draw_string(ThemeDB.fallback_font, Vector2(x0 + 3, ly2 + _lane_h - 8), "♪ " + mtrack, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, C_ACCENT2)
			var loop := str(row.get("music_loop", row.get("music_start", "")))
			for p in loop.split(","):
				var pv := p.to_float()
				if pv > 0:
					var lx := x0 + pv * px_per_frame
					draw_line(Vector2(lx, ly2 + 2), Vector2(lx, ly2 + _lane_h - 2), C_ACCENT2, 1.5)
			## 结尾拖柄（作者 1201：拖动结尾=调整播放时长）——hover/拖动中金色竖条
			var hend := Vector2(mrect.position.x + mrect.size.x, ly2 + _lane_h / 2.0)
			draw_line(hend + Vector2(-1, -6), hend + Vector2(-1, 6),
				C_ACCENT2 if (_mus_drag == i or _mus_hover == i) else Color(C_ACCENT2, 0.55), 2.0)
		## 背景轨（ogv/png 章内整条）
		var ly3 := _lane_y(3)''')

# 成员+命中+拖动（播放头拖拽同范式）
old = 'var _head_drag := false'
assert old in t, 'head drag anchor'
t = t.replace(old, '''var _head_drag := false
var _mus_drag := -1 ## 【m152】音乐结尾拖柄（章节 ri）
var _mus_hover := -1''')
# 信号声明（clip_dropped 旁）
old = 'signal clip_dropped(ri: int, clip_name: String, tick_rel: int) ## 【m151 #6 素材片段拖入落轨】'
assert old in t, 'signal anchor'
t = t.replace(old, old + '''
signal music_dur_written(ri: int, dur: int) ## 【m152 音乐结尾拖动=改播放时长】''')
# hover 检测（press 前 motion 顺手更新——简版：跳过 hover 仅拖动高亮）

# gui_input：按下命中拖柄→_mus_drag；release 落定
old = '''			## 播放头抓取（【m149 #5】全高竖带 ±10px——拖拽）'''
assert old in t, 'playhead grab anchor'
t = t.replace(old, '''			## 【m152】音乐结尾拖柄命中（右缘 ±7px 且在音乐轨 lane 内）
			var mh := _hit_mus_end(mb.position)
			if mh >= 0:
				_mus_drag = mh
				return
			## 播放头抓取（【m149 #5】全高竖带 ±10px——拖拽）''')
old = '''			_clip_drag = -1
			_clip_drag_name = ""
			_head_drag = false'''
assert old in t, 'release anchor'
t = t.replace(old, '''			_clip_drag = -1
			_clip_drag_name = ""
			_head_drag = false
			if _mus_drag >= 0:
				var row_m: Dictionary = rows[_mus_drag]
				var ro_m: Dictionary = _row_offsets[_mus_drag] if _mus_drag < _row_offsets.size() else {"x0": 0.0}
				var dur_m := maxi(int(round((mb.position.x - float(ro_m["x0"])) / px_per_frame)), 1)
				music_dur_written.emit(_mus_drag, dur_m)
				_mus_drag = -1''')
# motion：拖动预览宽（mm2 声明+写回 music_dur——release 时正式 emit）
old2 = '''	elif event is InputEventMouseMotion and _head_drag:
		var nf := int((event as InputEventMouseMotion).position.x / px_per_frame)'''
assert old2 in t, 'motion var anchor'
t = t.replace(old2, '''	elif event is InputEventMouseMotion and _mus_drag >= 0:
		var mm2 := event as InputEventMouseMotion
		var row_h: Dictionary = rows[_mus_drag]
		var ro_h: Dictionary = _row_offsets[_mus_drag] if _mus_drag < _row_offsets.size() else {"x0": 0.0}
		row_h["music_dur"] = str(maxi(int(round((mm2.position.x - float(ro_h["x0"])) / px_per_frame)), 1))
		queue_redraw()
	elif event is InputEventMouseMotion and _head_drag:
		var nf := int((event as InputEventMouseMotion).position.x / px_per_frame)''')
# hover（命中辅助+signal）
old = '''func _can_drop_data(pos: Vector2, data: Variant) -> bool:'''
assert old in t
t = t.replace(old, '''func _hit_mus_end(p: Vector2) -> int:
	## 音乐条右缘 ±7px 命中（返回章节 ri；无音乐轨=-1）
	for i in rows.size():
		var row: Dictionary = rows[i]
		if str(row.get("music_track", "")) == "" or i >= _row_offsets.size():
			continue
		var ro: Dictionary = _row_offsets[i]
		var mdur_s := str(row.get("music_dur", ""))
		var mus_w: float = (float(ro["x1"]) - float(ro["x0"])) if not (mdur_s != "" and mdur_s.is_valid_int()) else maxf(mdur_s.to_int() * px_per_frame, 12.0)
		var ex := float(ro["x0"]) + mus_w
		var ly := _lane_y(2)
		if absf(p.x - ex) <= 7.0 and p.y >= ly and p.y <= ly + _lane_h:
			return i
	return -1

func _can_drop_data(pos: Vector2, data: Variant) -> bool:''')
io.open(TC, 'w', encoding='utf-8', newline='\n').write(t)
print('timeline music ok')

# ============ ② 编辑器：enemypcs 恢复+music_dur 信号+对换+使用者跳转 ============
t = io.open(ED, encoding='utf-8').read()

# enemypcs 恢复（m148 误删——作者令纠正）
old = '''	"boss_data", "chars", "entrance_clips", "moves",'''
assert old in t, 'ch insp fields anchor'
t = t.replace(old, '''	"enemypcs", "boss_data", "chars", "entrance_clips", "moves", ## 【m152 纠偏恢复】m148 误删 enemypcs——#8 原意=恶性输入框堆叠而非数据本身''')

# 时间轴 music_dur 信号连接（拖结尾写回 _ch_rows）
old = '''	if not _tl_canvas.clip_dropped.is_connected(_tl_on_clip_dropped):
		_tl_canvas.clip_dropped.connect(_tl_on_clip_dropped) ## 【m151 #6】素材片段拖入落轨'''
assert old in t
t = t.replace(old, old + '''
	if not _tl_canvas.music_dur_written.is_connected(_tl_on_music_dur):
		_tl_canvas.music_dur_written.connect(_tl_on_music_dur) ## 【m152】音乐结尾拖动=改播放时长''')

# 回调（挂 _tl_toggle_snap 前）
old = 'func _tl_toggle_snap() -> void:'
assert old in t
t = t.replace(old, '''func _tl_on_music_dur(ri: int, dur: int) -> void:
	## 【m152 #6 追加】音乐条目结尾拖动=调整播放时长（章节属性 music_dur——表尾列）
	if ri < 0 or ri >= _ch_rows.size():
		return
	_ch_rows[ri]["music_dur"] = str(dur)
	_set_status("音乐播放时长已调至 %dtick（章节 %s）——章节页「保存」后落盘" % [dur, _ch_rows[ri].get("id", "")])

func _tl_toggle_snap() -> void:''', 1)

# —— 弹幕 ws 主次对换（作者令：参数面板=中央主位，显示预览=底坞次位）——
old = '''	## 【m132 板03 预览对换】中央=弹幕显示预览（_tabs 参数面板由坞装载迁底坞
	## ——_select 经 _append_common_preview 刷新中央预览，零逻辑重复）
	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(mid)
	_dm_preview_holder = ScrollContainer.new()
	_dm_preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dm_preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(_dm_preview_holder)
	_dm_preview_wrap = VBoxContainer.new()
	_dm_preview_holder.add_child(_dm_preview_wrap)
	return split'''
assert old in t, 'danmaku mid anchor'
new = '''	## 【m152 主次对换（作者 1201 三轮令）】中央=参数面板（通用参数/弹幕表达/使用者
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
t = t.replace(old, new)

# danmaku 坞分支：底坞=预览（tabs 不再迁底坞——已在中央）
old = '''			"danmaku":
				## 【m132 板03 对换】底坞=参数配置面板（_tabs 成员重挂——全部
				## 刷新逻辑引用透明）+使用者反查栏（板03 底坞条目）；右坞=色板
				var tp := _tabs.get_parent()
				if tp != null:
					tp.remove_child(_tabs)
				var brow := HBoxContainer.new()
				brow.add_theme_constant_override("separation", 8)
				brow.size_flags_vertical = Control.SIZE_EXPAND_FILL ## 【m151 #1】VBox 主轴 FILL≠EXPAND—— brow 只拿 min=31px（表单 28 字段全在但内容 0 高=作者"没有参数修改"真因）
				_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
				brow.add_child(_tabs)
				brow.add_child(_build_event_users_panel())
				_ws_dock_cache["danmaku"] = {"right": _build_palette_panel(), "bottom": brow}'''
assert old in t, 'danmaku dock anchor'
new = '''			"danmaku":
				## 【m152 主次对换（作者令）】底坞=弹幕显示预览（次位——m132 板03
				## 对换反向）；中央=参数面板+使用者（_build_danmaku_page 已装）；右坞=色板
				var brow := VBoxContainer.new()
				brow.size_flags_vertical = Control.SIZE_EXPAND_FILL
				_dm_preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
				brow.add_child(_dm_preview_holder)
				brow.add_child(_shell_cls_v2.make_label("弹幕显示预览（按住 Z 发射）——拖分割条加高；参数面板在中央（主位）", true, 10))
				_ws_dock_cache["danmaku"] = {"right": _build_palette_panel(), "bottom": brow}'''
t = t.replace(old, new)

# 使用者面板条目 metadata+双击跳转（重定向轻量——口径=片段/角色绑定）
old = '''	if _event_users_list.item_count == 0:
		_event_users_list.add_item("（无——尚无角色槽位挂载此事件）")'''
assert old in t, 'users list anchor'
new = '''	if _event_users_list.item_count == 0:
		_event_users_list.add_item("（无——尚无角色槽位挂载此事件）")
	if not _event_users_list.item_activated.is_connected(_on_user_jump):
		_event_users_list.item_activated.connect(_on_user_jump) ## 【m152 重定向·口径确认】双击使用者=跳角色工作区
	_event_users_list.tooltip_text = "双击使用者=跳转角色工作区（重定向=片段/角色绑定——自检批深化）"'''
t = t.replace(old, new)
old = 'func _palette_copy(hex: String, idx: int) -> void:'
assert old in t
t = t.replace(old, '''func _on_user_jump(idx: int) -> void:
	## 【m152】使用者条目双击=跳角色工作区（重定向轻量——完整改绑自检批）
	if idx < 0 or idx >= _event_users_list.item_count:
		return
	var txt := _event_users_list.get_item_text(idx)
	if txt.begins_with("（"):
		return
	_on_ws_selected("chara")
	_set_status("已跳转角色工作区：%s——槽位绑定在此查看/修改（重定向完整操作自检批深化）" % txt.trim_prefix("▸ "))

func _palette_copy(hex: String, idx: int) -> void:''', 1)
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor wires ok')
