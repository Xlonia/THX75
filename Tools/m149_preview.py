# -*- coding: utf-8 -*-
"""m149_preview —— 验收#4/#5 预览与播放专项（作者 1201 二轮反馈授权连做）
#5 播放头拖拽修复：全高命中带 ±10px（原=顶部 14px 带 ±8px——真实 GUI 几乎无法命中）
#4 ▶播放实装：_process 逐帧推进（tick=帧 60fps）+Z 循环+中央演练画面
   （clip_preview_canvas——场地框+片段条+激活高亮，随播放头联动）
   +预演当前片段按钮（片段首事件→现有弹幕预览浮窗）
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

# ============ ① timeline_canvas：播放头全高命中（#5 拖拽修复） ============
t = io.open(TC, encoding='utf-8').read()
old = '''			## 播放头抓取（顶部 14px 带）
			if mb.position.y <= 14 and absf(mb.position.x - playhead_frame * px_per_frame) <= 8.0:
				_head_drag = true'''
assert old in t, 'playhead hit anchor'
t = t.replace(old, '''			## 播放头抓取（【m149 #5】全高竖带 ±10px——原顶部 14px 带真实 GUI 几乎无法命中）
			if absf(mb.position.x - playhead_frame * px_per_frame) <= 10.0:
				_head_drag = true''')
io.open(TC, 'w', encoding='utf-8', newline='\n').write(t)
print('playhead hit ok')

# ============ ② danmaku_editor：播放状态机+演练画面+预演按钮 ============
t = io.open(ED, encoding='utf-8').read()

# 成员（挂 _tl_zoom 旁）
old = 'var _tl_zoom := 0.35'
assert old in t
t = t.replace(old, '''var _tl_zoom := 0.35
var _tl_playing := false ## 【m149 #4】▶ 播放=播放头逐帧推进（tick=帧 60fps）
var _tl_loop := false ## 【m149 #4】Z 循环=到链尾回 0 续播
var _cp_canvas = null ## clip_preview_canvas 实例（中央演练画面）''')

# ▶ 播放切换+Z 循环接线（_build_clipview_page 的播放行改造）
old = '''	var play := HBoxContainer.new()
	play.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(play)
	for pb in [["‹", -10], ["▶", 0], ["›", 10]]:
		var bb := Button.new()
		bb.text = pb[0]
		bb.focus_mode = Control.FOCUS_NONE
		bb.pressed.connect(_tl_step.bind(pb[1]))
		play.add_child(bb)
	var zloop := Button.new()
	zloop.text = "Z 循环"
	zloop.toggle_mode = true
	zloop.focus_mode = Control.FOCUS_NONE
	play.add_child(zloop)
	var note: Label = _shell_cls_v2.make_label("播放/循环=章节演练运行接线随剪辑批二段；‹›=播放头帧步进（联动底坞时间轴）", true, 10)
	v.add_child(note)
	return cc'''
assert old in t, 'play row anchor'
new = '''	var play := HBoxContainer.new()
	play.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(play)
	var back_b := Button.new()
	back_b.text = "‹"
	back_b.focus_mode = Control.FOCUS_NONE
	back_b.pressed.connect(_tl_step.bind(-10))
	play.add_child(back_b)
	var play_b := Button.new()
	play_b.text = "▶"
	play_b.focus_mode = Control.FOCUS_NONE
	play_b.pressed.connect(_tl_toggle_play)
	play.add_child(play_b)
	_tl_play_btn = play_b
	var fwd_b := Button.new()
	fwd_b.text = "›"
	fwd_b.focus_mode = Control.FOCUS_NONE
	fwd_b.pressed.connect(_tl_step.bind(10))
	play.add_child(fwd_b)
	var zloop := Button.new()
	zloop.text = "Z 循环"
	zloop.toggle_mode = true
	zloop.focus_mode = Control.FOCUS_NONE
	zloop.pressed.connect(func(): _tl_loop = zloop.button_pressed)
	play.add_child(zloop)
	var prev_b := Button.new()
	prev_b.text = "预演当前片段"
	prev_b.focus_mode = Control.FOCUS_NONE
	prev_b.pressed.connect(_preview_active_clip)
	play.add_child(prev_b)
	var note: Label = _shell_cls_v2.make_label("▶=逐帧推进（tick=帧）｜拖播放头竖线定位｜预演=片段首事件弹幕浮窗（Z 发射）", true, 10)
	v.add_child(note)
	return cc'''
t = t.replace(old, new)
# 演练画面占位替换
old = '''	var cl := Label.new()
	cl.text = "章节演练预览\\n（章节画面运行位——▶ 接线随剪辑批二段）"
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.add_theme_color_override("font_color", _shell_cls_v2.C_TEXT_DIM)
	canvas.add_child(cl)
	v.add_child(canvas)'''
assert old in t, 'placeholder anchor'
t = t.replace(old, '''	canvas.add_child(_build_preview_canvas())
	v.add_child(canvas)''')

# 新函数块（挂 _tl_step 之后）
old = '''func _tl_step(d: int) -> void:
	if _tl_canvas != null:
		_tl_canvas.set_playhead(_tl_canvas.playhead_frame + d)'''
assert old in t, 'tl_step anchor'
new = old + '''

## —— 【m149 #4/#5】播放状态机+演练画面联动 ——
var _tl_play_btn: Button = null

func _tl_chain_max() -> int:
	var mx := 600
	for ch in _ch_rows:
		for seg in str(ch.get("entrance_clips", "")).split(";", false):
			var at := seg.find("@")
			var nm := seg.substr(0, at) if at >= 0 else seg
			var tk := seg.substr(at + 1).to_int() if at >= 0 else 0
			mx = maxi(mx, tk + int(_clip_lengths_map().get(nm, 100)))
	return mx

func _tl_toggle_play() -> void:
	_tl_playing = not _tl_playing
	if _tl_play_btn != null:
		_tl_play_btn.text = "⏸" if _tl_playing else "▶"
	_set_status("播放%s（tick=帧 60fps%s）" % ("中——播放头逐帧推进" if _tl_playing else "已暂停",
		"｜Z 循环=开" if _tl_loop else ""))

func _process(delta: float) -> void:
	if _tl_playing and _tl_canvas != null:
		var nf: int = _tl_canvas.playhead_frame + 1
		if nf >= _tl_chain_max():
			if _tl_loop:
				nf = 0
			else:
				_tl_playing = false
				if _tl_play_btn != null:
					_tl_play_btn.text = "▶"
		_tl_canvas.set_playhead(nf)
		_tl_canvas.playhead_moved.emit(nf)

func _cp_refresh() -> void:
	if _cp_canvas != null and _tl_canvas != null:
		_cp_canvas.set_state(_ch_rows, _tl_canvas.playhead_frame, _clip_lengths_map())

func _build_preview_canvas() -> Control:
	var cpc_cls: GDScript = load((get_script() as GDScript).resource_path.get_base_dir() + "/ui_v2/clip_preview_canvas.gd")
	_cp_canvas = cpc_cls.new()
	_cp_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cp_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cp_canvas.set_state(_ch_rows, 0, _clip_lengths_map())
	return _cp_canvas

func _preview_active_clip() -> void:
	## 预演当前片段=播放头激活片段的首事件→弹幕预览浮窗（Z 发射）
	if _tl_canvas == null:
		return
	var ph: int = _tl_canvas.playhead_frame
	var act_nm := ""
	for ch in _ch_rows:
		for seg in str(ch.get("entrance_clips", "")).split(";", false):
			var at := seg.find("@")
			var nm := seg.substr(0, at) if at >= 0 else seg
			var tk := seg.substr(at + 1).to_int() if at >= 0 else 0
			if ph >= tk and ph < tk + int(_clip_lengths_map().get(nm, 100)):
				act_nm = nm
	if act_nm == "":
		_set_status("预演：播放头不在任何片段上——拖播放头或点片段条")
		return
	var cd: Variant = null
	for c in GameGlobals.editor_clips:
		if str(c.clip_name) == act_nm:
			cd = c
			break
	if cd == null:
		_set_status("预演：片段 %s 不在工作集（编辑器态工作集种子见验收#3 修复）" % act_nm)
		return
	var ev_nm := ""
	var evs_names: Array = cd.ticks.keys() if "ticks" in cd else []
	if not evs_names.is_empty():
		ev_nm = str(evs_names[0])
	for i in events.size():
		if events[i].event_name == ev_nm:
			selected_idx = i
			_open_preview_window()
			return
	_set_status("预演：片段 %s 的事件 %s 不在事件表" % [act_nm, ev_nm])'''
t = t.replace(old, new)

# 底坞时间轴挂载处：playhead_moved→演练画面联动
old = '''	_tl_canvas.clip_lengths = _clip_lengths_map()'''
assert old in t
t = t.replace(old, old + '''
	if not _tl_canvas.playhead_moved.is_connected(_cp_refresh):
		_tl_canvas.playhead_moved.connect(_cp_refresh) ## 【m149 #4】演练画面随播放头''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor preview ok')
