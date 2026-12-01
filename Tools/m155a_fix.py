# -*- coding: utf-8 -*-
"""m155a —— A3 修正五动作（作者四轮反馈）+ A2 修正（锚点接管鼠标）
A3：
  ① 通用参数页删判定盒-材质展示（_append_common_preview 从 _build_tabs 移除）
  ② 颜色相关输入框（color_adv+SCHEMA_COLOR）→色板面板"事件颜色（AB 面）"节
     （_select 动态重挂——直接在色板处配置 AB 面颜色=A5 归位一并完成）
  ③ 中央预览区（材质展示卡）→右坞第二标签页〔色板|展示〕+操作条随迁
  ④ prow 右侧使用者栏删去（_refresh_event_users 已有判空）
  ⑤ 底坞事件列表面板舍弃（素材库弹幕类别承担选取——"多出的面板可以舍弃"）；
     底坞=符卡列表+表达式速查+变量/运算速查（参数与运算引入工具·接替）
A2：播放头不受鼠标控制（纯播放推进指示器）；锚点继承原播放头全部鼠标交互
  （全高拖拽+右键空降=动锚点；播放坞点击=齐动保留；播放中拖锚点不碰播放头）
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

t = io.open(ED, encoding='utf-8').read()

# ============ ① 通用参数页删展示卡 ============
old = '''	var common_page: Control = _make_form_page("通用参数", SCHEMA_COMMON + SCHEMA_COLOR, ev)
	_append_common_preview(common_page, ev)
	_tabs.add_child(common_page)'''
assert old in t, 'tabs common anchor'
t = t.replace(old, '''	var common_page: Control = _make_form_page("通用参数", SCHEMA_COMMON + SCHEMA_COLOR, ev)
	## 【m155 A3①】通用参数页判定盒-材质展示删去（与展示页重复——作者令）
	_tabs.add_child(common_page)''')

# ============ ② color_adv 移出色板外 schema→色板内嵌颜色节 ============
old = '''	["color_adv", "颜色(#hex)·高级RGB", "color_adv"],
'''
assert old in t, 'color_adv schema anchor'
t = t.replace(old, '''	## 【m155 A3②】color_adv 移色板"事件颜色"节（直接在色板处配置 AB 面颜色=A5 归位）
''')
# 色板面板加颜色节（挂 _build_palette_panel 尾部——找函数末尾。用 tools 行后锚）
old = '''	for t in [["＋ 新建", _palette_new], ["✎ 修改", _palette_edit_sel], ["🗑 删除", _palette_del_sel]]:
		var b := Button.new()
		b.text = t[0]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(t[1])
		tools.add_child(b)'''
assert old in t, 'palette tools anchor'
new = old + '''
	## 【m155 A3②/A5】事件颜色（AB 面）节——直接在色板处配置（_select 动态重挂）
	v.add_child(HSeparator.new())
	v.add_child(_shell_cls_v2.make_label("事件颜色（AB 面·随选中事件）", false, 11))
	var cbox := VBoxContainer.new()
	cbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cbox)
	_palette_color_box = cbox
	_palette_color_refresh()'''
t = t.replace(old, new)
# 成员+刷新函数
old = 'var _palette_grid: GridContainer = null'
if old not in t:
    old = 'var _palette_grid = null'
assert old in t, 'palette grid member'
t = t.replace(old, old + '''
var _palette_color_box: VBoxContainer = null ## 【m155 A3②】色板内嵌颜色表单容器

func _palette_color_refresh() -> void:
	## 事件颜色（AB 面）表单——随选中事件重挂（color_adv+hue/saturation）
	if _palette_color_box == null:
		return
	for c in _palette_color_box.get_children():
		_palette_color_box.remove_child(c)
	if selected_idx < 0 or selected_idx >= events.size():
		var l := Label.new()
		l.text = "（选中一个弹幕事件后在此配置 AB 面颜色）"
		l.add_theme_font_size_override("font_size", 11)
		_palette_color_box.add_child(l)
		return
	_palette_color_box.add_child(_make_form_page("事件颜色",
		[["color_adv", "颜色(#hex)·高级RGB", "color_adv"]] + SCHEMA_COLOR, events[selected_idx]))''')
# _select 联动（_refresh_event_users 调用处旁）
old = '''	_refresh_event_users(events[i]) ## 【m133】使用者反查联动'''
assert old in t, 'select users anchor'
t = t.replace(old, old + '''
	_palette_color_refresh() ## 【m155 A3②】色板颜色节随选中重挂''')

# ============ ③ 中央 pvside 删→右坞〔色板|展示〕 ============
old = '''	var pvside := VBoxContainer.new()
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
	return split'''
assert old in t, 'pvside anchor'
t = t.replace(old, '''	## 【m155 A3③】中央预览区移右坞〔色板|展示〕双标签页——中央=参数满幅
	return split''')

# ============ ④ prow 使用者栏删 + 中央满幅 ============
old = '''	var prow := HBoxContainer.new()
	prow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prow.add_theme_constant_override("separation", 8)
	pside.add_child(prow)
	_tabs = TabContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prow.add_child(_tabs)
	prow.add_child(_build_event_users_panel())'''
assert old in t, 'prow users anchor'
t = t.replace(old, '''	var prow := HBoxContainer.new()
	prow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prow.add_theme_constant_override("separation", 8)
	pside.add_child(prow)
	_tabs = TabContainer.new()
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prow.add_child(_tabs)
	## 【m155 A3④】右侧使用者栏删去（重复——作者令；反查数据 _refresh_event_users 判空安全）''')

# ============ ⑤ 底坞：事件列表舍弃+运算速查 ============
old = '''	## 事件列表（中央面板下沉——_list 成员引用透明）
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
		lbtns.add_child(b)'''
assert old in t, 'dock evbox anchor'
t = t.replace(old, '''	## 【m155 A3⑤】事件列表面板舍弃（素材库"弹幕"类别承担选取——多出的面板可舍弃）
	## 事件新建/重命名/删除等入口→左坞素材库"弹幕"类别（双击跳转）+顶栏
	var evbox := VBoxContainer.new()
	evbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(evbox)
	evbox.add_child(_shell_cls_v2.make_label("事件选取走左坞素材库「弹幕」类别（双击跳转）——此处为参数与运算引入工具", true, 10))
	var ql := Label.new()
	ql.text = "常用变量：t=帧时刻　emit=发射帧　· 常用运算：sin/cos/abs/min/max/rnd/rnd_range/deg_to_rad"
	ql.add_theme_font_size_override("font_size", 11)
	ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	evbox.add_child(ql)''')

# ============ ⑥ 右坞〔色板|展示〕双标签 ============
old = '''				_ws_dock_cache["danmaku"] = {"right": _build_palette_panel(), "bottom": _build_dm_dock_bottom()}'''
assert old in t, 'dock right anchor'
t = t.replace(old, '''				_ws_dock_cache["danmaku"] = {"right": _build_dm_dock_right(), "bottom": _build_dm_dock_bottom()} ## 【m155 A3③】〔色板|展示〕''')
old = '''func _build_dm_dock_bottom() -> Control:'''
assert old in t
t = t.replace(old, '''func _build_dm_dock_right() -> Control:
	## 【m155 A3③】右坞双标签〔色板（含事件颜色 AB 面）｜展示（材质/判定盒+操作条）〕
	var tab := TabContainer.new()
	tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pal := _build_palette_panel()
	pal.name = "色板"
	tab.add_child(pal)
	var pv := VBoxContainer.new()
	pv.name = "展示"
	pv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dm_preview_holder = ScrollContainer.new()
	_dm_preview_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dm_preview_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(_dm_preview_holder)
	_dm_preview_wrap = VBoxContainer.new()
	_dm_preview_holder.add_child(_dm_preview_wrap)
	var pvops := HBoxContainer.new()
	pvops.alignment = BoxContainer.ALIGNMENT_END
	pvops.add_theme_constant_override("separation", 4)
	pv.add_child(pvops)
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
	tab.add_child(pv)
	return tab

func _build_dm_dock_bottom() -> Control:''')

# ============ ⑦ A2：锚点接管鼠标 ============
old = '''			## 播放头抓取（【m149 #5】全高竖带 ±10px——拖拽）
			elif absf(mb.position.x - playhead_frame * px_per_frame) <= 10.0:
				_head_drag = true'''
assert old in t, 'head drag branch anchor'
t = t.replace(old, '''			## 【m155 A2 修正】播放头不受鼠标控制（纯播放推进指示器）——锚点继承
			## 原播放头全部鼠标交互（全高竖带拖拽=动锚点）
			elif absf(mb.position.x - anchor_frame * px_per_frame) <= 10.0:
				_head_drag = true ## 语义复用：拖拽中=动锚点''')
old = '''	elif event is InputEventMouseMotion and _head_drag:
		var nf := int((event as InputEventMouseMotion).position.x / px_per_frame)
		if nf != playhead_frame:
			set_playhead(nf)
			playhead_moved.emit(playhead_frame)'''
assert old in t, 'head motion anchor'
t = t.replace(old, '''	elif event is InputEventMouseMotion and _head_drag:
		## 【m155 A2 修正】拖拽=动锚点（播放中不碰播放头；非播放时播放头随锚点）
		var na := maxi(int((event as InputEventMouseMotion).position.x / px_per_frame), 0)
		if na != anchor_frame:
			set_anchor_frame(na)
			if not _playing_ref():
				set_playhead(na)
				playhead_moved.emit(playhead_frame)''')
# 右键空降=动锚点（原右键空降动 playhead）
old = '''		## 【m150 双重定位②】右键剪辑区域=播放头空降（点击处 tick）
		var rbm := event as InputEventMouseButton
		set_playhead(int(rbm.position.x / px_per_frame))
		playhead_moved.emit(playhead_frame)'''
assert old in t, 'right drop anchor'
t = t.replace(old, '''		## 【m155 A2 修正】右键=锚点空降（播放头不受鼠标控制）
		var rbm := event as InputEventMouseButton
		set_anchor_frame(maxi(int(rbm.position.x / px_per_frame), 0))
		if not _playing_ref():
			set_playhead(anchor_frame)
			playhead_moved.emit(playhead_frame)''')
# _playing_ref（canvas 无 playing 成员——编辑器持有；canvas 加 playing 状态镜像）
old = 'var head_visible := true ## 暂停=播放头移除（锚点不动）'
assert old in t
t = t.replace(old, '''var head_visible := true ## 暂停=播放头移除（锚点不动）
var playing := false ## 【m155 A2】播放中镜像（编辑器 _tl_toggle_play 同步——拖锚点不碰播放头用）''')
old = '''func set_anchor_frame(f: int) -> void:'''
assert old in t
t = t.replace(old, '''func _playing_ref() -> bool:
	return playing

func set_anchor_frame(f: int) -> void:''')
io.open(TC, 'w', encoding='utf-8', newline='\n').write(t)
print('canvas A2 ok')

# 编辑器：_tl_toggle_play 同步 playing 镜像
t = io.open(ED, encoding='utf-8').read()
old = '''	_tl_playing = not _tl_playing
	if _tl_playing and _tl_canvas != null:
		_tl_canvas.head_visible = true
		_tl_canvas.set_playhead(_tl_canvas.anchor_frame) ## 从锚点起播
	if (not _tl_playing) and _tl_canvas != null:
		_tl_canvas.head_visible = false ## 暂停=移除播放头（锚点不动）'''
assert old in t, 'toggle anchor2'
t = t.replace(old, '''	_tl_playing = not _tl_playing
	if _tl_canvas != null:
		_tl_canvas.playing = _tl_playing ## 【m155 A2】镜像（拖锚点不碰播放头）
	if _tl_playing and _tl_canvas != null:
		_tl_canvas.head_visible = true
		_tl_canvas.set_playhead(_tl_canvas.anchor_frame) ## 从锚点起播
	if (not _tl_playing) and _tl_canvas != null:
		_tl_canvas.head_visible = false ## 暂停=移除播放头（锚点不动）''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor A2 sync ok')
