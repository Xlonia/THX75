# -*- coding: utf-8 -*-
"""m154b —— A1 终止符机制 + #10 运动关键帧菱形手柄（作者确认四项连做后半）
A1（v2 意见区 011219d2f649+策划案）：终止符=片段必有的标识，代替媒体规定片段时长
  （否则顶天 25.6s=256 tick）——ClipData.end_tick（-1=无→length_ticks 兜底）
  +effective_length()（时间轴块宽/预演/帧格条统一时长源）+CSV 5 列尾追加兼容
  +片段详情终止符 SpinBox+帧格条终止符红标。
#10（对照清单余项·策划案"运动关键帧"）：时间轴角色轨关键帧菱形（moves="名@tick:x,y
  [|cx,cy]"解析——ChapterData.parse_moves 同源）+拖动改 tick 写回+红点提示。
"""
import io

CD = 'addons/thxgamekit/kit/addons/thx_gamekit/core/flow/clip_data.gd'
ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

# ============ ① ClipData：end_tick+effective_length+CSV 5 列 ============
t = io.open(CD, encoding='utf-8').read()
old = '''var group := ""'''
assert old in t, 'group anchor'
t = t.replace(old, '''var group := ""
## 【m154 A1 终止符（作者批复+策划案"终止符：整个片段的结束，要不然它的长度
## 将会顶天25.6秒"）】终止符=片段必有的标识——代替媒体规定片段时长；
## -1=未设（回退 length_ticks 最低长度语义）
var end_tick := -1

func effective_length() -> int:
	## 权威时长源：终止符优先（时间轴块宽/预演/帧格条统一走此）
	return end_tick if end_tick > 0 else length_ticks''')
old = '''			cd.group = cells[3].strip_edges()'''
assert old in t, 'parse group anchor'
t = t.replace(old, '''			cd.group = cells[3].strip_edges()
		if cells.size() > 4 and cells[4].strip_edges() != "" and cells[4].strip_edges().is_valid_int():
			cd.end_tick = clampi(cells[4].strip_edges().to_int(), 1, 256) ## 【m154 A1】第 5 列终止符（4 列旧文件兼容）''')
old = '''	return "%s,%d,\\"%s\\",%s" % [clip_name, length_ticks, j.replace("\\"", "\\"\\""), group]'''
assert old in t, 'row fmt anchor'
t = t.replace(old, '''	return "%s,%d,\\"%s\\",%s,%d" % [clip_name, length_ticks, j.replace("\\"", "\\"\\""), group, end_tick]''')
old = '''	var lines: Array[String] = ["clip_name,length,ticks,group"]'''
assert old in t, 'csv header anchor'
t = t.replace(old, '''	var lines: Array[String] = ["clip_name,length,ticks,group,end_tick"] ## 【m154 A1】5 列''')
io.open(CD, 'w', encoding='utf-8', newline='\n').write(t)
print('clip_data ok')

# ============ ② 编辑器：终止符 SpinBox+帧格红标+lengths 统一时长源 ============
t = io.open(ED, encoding='utf-8').read()
old = '''	var len_s := SpinBox.new()
	len_s.min_value = 1
	len_s.max_value = 256 ## 【m87 作者裁定】上限 256（更长交给章节剪辑—— scheme 章节剪辑）
	len_s.value = cd.length_ticks
	len_s.prefix = "最低长度(0.1s) "
	len_s.value_changed.connect(func(v): cd.length_ticks = int(v))
	meta.add_child(len_s)'''
assert old in t, 'len spin anchor'
t = t.replace(old, old + '''
	## 【m154 A1】终止符 SpinBox（0=无——权威时长源见 effective_length）
	var end_s := SpinBox.new()
	end_s.min_value = 0
	end_s.max_value = 256
	end_s.value = cd.end_tick if cd.end_tick > 0 else 0
	end_s.prefix = "终止符 "
	end_s.tooltip_text = "终止符=片段必有的结束标识（代替媒体规定时长；0=未设，时长回退最低长度）"
	end_s.value_changed.connect(func(v):
		cd.end_tick = int(v) if int(v) > 0 else -1
		_refresh_clip_detail())
	meta.add_child(end_s)''')
old = '''	var total := maxi(cd.length_ticks, cd.ticks.keys().max() + 1 if not cd.ticks.is_empty() else 0)'''
assert old in t, 'total anchor'
t = t.replace(old, '''	var total := maxi(cd.effective_length(), cd.ticks.keys().max() + 1 if not cd.ticks.is_empty() else 0) ## 【m154 A1】终止符=权威时长''')
old = '''		cell.button_pressed = (tick == _clip_sel_tick)
		strip.add_child(cell)'''
assert old in t, 'cell anchor'
t = t.replace(old, '''		cell.button_pressed = (tick == _clip_sel_tick)
		if cd.end_tick > 0 and tick == cd.end_tick - 1:
			## 【m154 A1】终止符格红标（策划案：终止符=整个片段的结束）
			cell.text = "⏹\\n" + str(tick % 10)
			cell.add_theme_color_override("font_color", Color("b50321"))
			cell.tooltip_text = "⏹ 终止符（片段在此结束——时长 %dtick）" % cd.effective_length()
		strip.add_child(cell)''')
# 时间轴/预演统一时长源
old = '''	for cd2 in GameGlobals.editor_clips:
		out[cd2.clip_name] = cd2.length_ticks'''
assert old in t, 'lengths map anchor'
t = t.replace(old, '''	for cd2 in GameGlobals.editor_clips:
		out[cd2.clip_name] = cd2.effective_length() ## 【m154 A1】终止符=权威时长源''')
old = '''	for k in THXKit.clips:
		if not out.has(str(k)):
			out[str(k)] = THXKit.clips[k].length_ticks'''
assert old in t, 'lengths reg anchor'
t = t.replace(old, '''	for k in THXKit.clips:
		if not out.has(str(k)):
			out[str(k)] = THXKit.clips[k].effective_length()''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor A1 ok')

# ============ ③ timeline_canvas：moves 关键帧菱形（#10） ============
t = io.open(TC, encoding='utf-8').read()
# 成员
old = '''var _mus_drag := -1 ## 【m152】音乐结尾拖柄（章节 ri）'''
assert old in t, 'mus member anchor'
t = t.replace(old, '''var _mus_drag := -1 ## 【m152】音乐结尾拖柄（章节 ri）
var _kf_drag := -1 ## 【m154 #10】运动关键帧菱形拖动（章节 ri；-1=无）
var _kf_drag_name := ""
var _kf_drag_old := -1
var _kf_drag_tick := -1''')
# 信号
old = 'signal music_dur_written(ri: int, dur: int) ## 【m152 音乐结尾拖动=改播放时长】'
assert old in t
t = t.replace(old, old + '''
signal moves_moved(ri: int, mv_name: String, old_tick: int, new_tick: int) ## 【m154 #10 关键帧拖动】''')
# 角色轨绘制段后追加菱形（角色轨循环内——找 chars 条目绘制锚）
old = '''			draw_string(ThemeDB.fallback_font, Vector2(bx0 + 3, ly0 + _lane_h - 8), parts[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8e8e8"))'''
assert old in t, 'char lane anchor'
t = t.replace(old, old + '''
		## 【m154 #10】运动关键帧菱形（moves="名@tick:x,y[|cx,cy]"——名匹配本条目）
		for mv in _moves_of(str(row.get("moves", "")), str(parts[0])):
			var mx := x0 + mv * px_per_frame
			var my := ly0 + _lane_h / 2.0
			var hot: bool = (_kf_drag >= 0 and _kf_drag_name == str(parts[0]) and rows.find(row) == _kf_drag)
			var mtx := (x0 + _kf_drag_tick * px_per_frame) if (hot and _kf_drag_tick >= 0) else mx
			draw_colored_polygon(PackedVector2Array([
				Vector2(mtx, my - 6), Vector2(mtx + 6, my), Vector2(mtx, my + 6), Vector2(mtx - 6, my)]),
				Color("eeb30b") if hot else Color("eeb30b", 0.75))''')
# helper（菱形 tick 列表——解析 moves）
old = 'func _hit_mus_end(p: Vector2) -> int:'
assert old in t
t = t.replace(old, '''func _moves_of(cell: String, chara_name: String) -> Array:
	## 【m154 #10】本章节 moves 中属于指定角色的关键帧 tick 列表
	var out: Array = []
	for seg in cell.split(";", false):
		var s2 := seg.strip_edges()
		var ai := s2.find("@")
		var ci := s2.find(":")
		if ai < 0 or ci < 0 or ci < ai:
			continue
		if s2.substr(0, ai).strip_edges() != chara_name:
			continue
		out.append(int(s2.substr(ai + 1, ci - ai - 1).strip_edges()))
	return out

func _hit_kf(p: Vector2) -> Dictionary:
	## 菱形命中（±7px）——返回 {ri, name, tick} 或空
	for ri in rows.size():
		var row: Dictionary = rows[ri]
		if ri >= _row_offsets.size():
			continue
		var ro: Dictionary = _row_offsets[ri]
		var ly0 := _lane_y(0)
		if p.y < ly0 - 8 or p.y > ly0 + _lane_h + 8:
			continue
		for seg in str(row.get("chars", "")).split(";", false):
			var parts2 := seg.split(":")
			if parts2.is_empty():
				continue
			var cn := str(parts2[0])
			for mv in _moves_of(str(row.get("moves", "")), cn):
				var mx := float(ro["x0"]) + mv * px_per_frame
				var my := ly0 + _lane_h / 2.0
				if absf(p.x - mx) <= 7.0 and absf(p.y - my) <= 9.0:
					return {"ri": ri, "name": cn, "tick": mv}
	return {}

func _hit_mus_end(p: Vector2) -> int:''')
# press：菱形命中优先（播放头抓取前）
old = '''			## 【m152】音乐结尾拖柄命中（右缘 ±7px 且在音乐轨 lane 内）'''
assert old in t
t = t.replace(old, '''			## 【m154 #10】运动关键帧菱形命中（拖动改 tick）
			var kf := _hit_kf(mb.position)
			if not kf.is_empty():
				_kf_drag = int(kf["ri"])
				_kf_drag_name = str(kf["name"])
				_kf_drag_old = int(kf["tick"])
				_kf_drag_tick = _kf_drag_old
				return
			## 【m152】音乐结尾拖柄命中（右缘 ±7px 且在音乐轨 lane 内）''')
# release：写回
old = '''			if _mus_drag >= 0:
				var row_m: Dictionary = rows[_mus_drag]'''
assert old in t
t = t.replace(old, '''			if _kf_drag >= 0:
				var nf_tick := maxi(_kf_drag_tick, 0)
				if nf_tick != _kf_drag_old:
					moves_moved.emit(_kf_drag, _kf_drag_name, _kf_drag_old, nf_tick)
				_kf_drag = -1
				_kf_drag_name = ""
			if _mus_drag >= 0:
				var row_m: Dictionary = rows[_mus_drag]''')
# motion：拖动预览
old = '''	elif event is InputEventMouseMotion and _mus_drag >= 0:'''
assert old in t
t = t.replace(old, '''	elif event is InputEventMouseMotion and _kf_drag >= 0:
		var mmk := event as InputEventMouseMotion
		var rok: Dictionary = _row_offsets[_kf_drag] if _kf_drag < _row_offsets.size() else {"x0": 0.0}
		_kf_drag_tick = maxi(int(round((mmk.position.x - float(rok["x0"])) / px_per_frame)), 0)
		queue_redraw()
	elif event is InputEventMouseMotion and _mus_drag >= 0:''')
io.open(TC, 'w', encoding='utf-8', newline='\n').write(t)
print('canvas kf ok')

# ============ ④ 编辑器：moves_moved 连接+写回 ============
t = io.open(ED, encoding='utf-8').read()
old = '''	if not _tl_canvas.music_dur_written.is_connected(_tl_on_music_dur):
		_tl_canvas.music_dur_written.connect(_tl_on_music_dur) ## 【m152】音乐结尾拖动=改播放时长'''
assert old in t
t = t.replace(old, old + '''
	if not _tl_canvas.moves_moved.is_connected(_tl_on_moves_moved):
		_tl_canvas.moves_moved.connect(_tl_on_moves_moved) ## 【m154 #10】关键帧菱形拖动''')
old = '''func _tl_on_music_dur(ri: int, dur: int) -> void:'''
assert old in t
t = t.replace(old, '''func _tl_on_moves_moved(ri: int, mv_name: String, old_tick: int, new_tick: int) -> void:
	## 【m154 #10】关键帧拖动写回 moves（段前缀"名@旧tick:"→"名@新tick:"——phy/ctrl 修饰保留）
	if ri < 0 or ri >= _ch_rows.size():
		return
	var raw := str(_ch_rows[ri].get("moves", ""))
	var out: PackedStringArray = []
	for seg in raw.split(";", false):
		var s2 := seg.strip_edges()
		var ai := s2.find("@")
		var ci := s2.find(":")
		if ai >= 0 and ci > ai:
			var nm := s2.substr(0, ai).strip_edges()
			var tk := int(s2.substr(ai + 1, ci - ai - 1).strip_edges()) if s2.substr(ai + 1, ci - ai - 1).strip_edges().is_valid_int() else -1
			if nm == mv_name and tk == old_tick:
				s2 = "%s@%d:%s" % [nm, new_tick, s2.substr(ci + 1)]
		out.append(s2)
	_ch_rows[ri]["moves"] = ";".join(out)
	_tl_canvas.set_rows(_ch_rows)
	_set_status("运动关键帧 %s 已移至 tick %d（章节页「保存」后落盘）" % [mv_name, new_tick])

func _tl_on_music_dur(ri: int, dur: int) -> void:''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor kf ok')
