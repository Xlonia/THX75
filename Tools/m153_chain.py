# -*- coding: utf-8 -*-
"""m153_chain —— #9/#10 两层重构（自检批·Penpot 板04 权威落地）
① 关卡 ws 双页签：章节链（块链画布=关卡级主视图·板04 中央）+ 章节数据（旧表单降级）
② 右坞章节属性 V2（专用控件替代文本框——板04 右坞权威）：
   transition/loop=下拉｜midboss=勾选｜order=数字｜goto/skip=表达式框（保留文本）
   ｜enemypcs=数字｜chars=行编辑器（名:进:出:坐标:运动 分列——#10 核心）
   ｜音乐/背景/入口片段=文本+待办标签（音乐库选择器/运动关键帧菱形手柄=余项）
③ 块链选中⇄右坞联动（chapter_picked→检查器；检查器改动→块链刷新）
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'

t = io.open(ED, encoding='utf-8').read()

# ============ ① chapter ws 双页签 + chain 页 ============
old = '''	"chapter": [["chapter", "关卡"]],'''
assert old in t, 'ws tabs anchor'
t = t.replace(old, '''	"chapter": [["chain", "章节链"], ["chapter", "章节数据"]], ## 【m153 #9 板04】块链=关卡级主视图''')
old = '"clipview": Control.new(), "fieldcv": Control.new() }'
assert old in t
t = t.replace(old, '"clipview": Control.new(), "fieldcv": Control.new(), "chain": Control.new() }')
old = '''	_mount_page("fieldcv", _build_fieldcv_page())'''
assert old in t
t = t.replace(old, old + '''
	if key == "chain" and _pages["chain"].get_child_count() == 0:
		_mount_page("chain", _build_chain_page()) ## 【m153 #9 顺序块链】''')

# ============ ② 坞分支：chapter 右坞换 V2 检查器 ============
old = '''				_ws_dock_cache["chapter"] = {"right": _build_chapter_inspector(), "bottom": _build_timeline_panel()}'''
assert old in t, 'chapter dock anchor'
t = t.replace(old, '''				_ws_dock_cache["chapter"] = {"right": _build_chapter_insp2(), "bottom": _build_timeline_panel()} ## 【m153 #10 专用控件版】''')

# ============ ③ 新函数块（块链页+V2 检查器+chars 行编辑器） ============
old = '''func _warn_pkg_plugins(path: String, missing: Array[String]) -> void:'''
assert old in t, 'func anchor'
new = '''## =============================================================
## 【m153 #9/#10 两层重构（Penpot 板04 权威）】中央=顺序块链（章间连接可视化
## ——关卡级只放链编排+行为检测摘要）；右坞=章节属性专用控件（下拉/勾选/数字/
## 表达式框/chars 行编辑器——章节级内容交章节设置）。
## =============================================================
var _chain_cv = null
var _ci2_grid: GridContainer = null
var _ci2_chars: VBoxContainer = null
const _CH_ENUMS := {"transition": ["next", "continue"], "loop": ["", "flow", "trigged", "slug", "loop"]}

func _build_chain_page() -> Control:
	var v := VBoxContainer.new()
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var cc_cls: GDScript = load((get_script() as GDScript).resource_path.get_base_dir() + "/ui_v2/chain_canvas.gd")
	_chain_cv = cc_cls.new()
	_chain_cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chain_cv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chain_cv.custom_minimum_size = Vector2(0, 260)
	_chain_cv.set_rows(_ch_rows)
	_chain_cv.chapter_picked.connect(_chain_on_pick)
	sc.add_child(_chain_cv)
	if _fr_rows.is_empty():
		pass
	v.add_child(_shell_cls_v2.make_label("章块=章节（底色 next=青/continue=灰）｜goto/skip=块间标注（条件表达式）｜点选章块→右坞章节属性", true, 10))
	return v

func _chain_on_pick(ri: int) -> void:
	if _chap_insp_pick != null and ri >= 0 and ri < _chap_insp_pick.item_count:
		_chap_insp_pick.select(ri)
		_refresh_chap_fields()
	_refresh_ci2()

func _build_chapter_insp2() -> Control:
	## 【m153 #10 板04 右坞权威】章节属性专用控件版
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	_chap_insp_pick = OptionButton.new()
	for i in _ch_rows.size():
		_chap_insp_pick.add_item("%s（%s）" % [_ch_rows[i].get("name", ""), _ch_rows[i].get("id", "")])
	_chap_insp_pick.item_selected.connect(_chap_insp_changed)
	v.add_child(_chap_insp_pick)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(sc)
	var g := GridContainer.new()
	g.name = "CI2Fields"
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 10)
	sc.add_child(g)
	_ci2_grid = g
	v.add_child(_shell_cls_v2.make_label("接续/循环=下拉｜道中boss=勾选｜goto/skip=条件表达式（章ID|条件）——章节页「保存」后落盘", true, 10))
	_refresh_ci2()
	return v

func _refresh_ci2() -> void:
	if _ci2_grid == null:
		return
	var ri: int = _chap_insp_pick.selected if _chap_insp_pick != null and _chap_insp_pick.item_count > 0 else -1
	for c in _ci2_grid.get_children():
		_ci2_grid.remove_child(c)
	if ri < 0 or ri >= _ch_rows.size():
		_ci2_grid.add_child(_shell_cls_v2.make_label("（无章节——块链＋新建章节后可选）", true, 11))
		return
	var row: Dictionary = _ch_rows[ri]
	## 只读 id
	_ci2_grid.add_child(_shell_cls_v2.make_label("ID", true, 11))
	_ci2_grid.add_child(_shell_cls_v2.make_label(str(row.get("id", "")), false, 11))
	## 名称
	_ci2_grid.add_child(_shell_cls_v2.make_label("名称", true, 11))
	_ci2_name_e = LineEdit.new()
	_ci2_name_e.text = str(row.get("name", ""))
	_ci2_name_e.text_submitted.connect(func(t: String): _ci2_save(ri, "name", t))
	_ci2_name_e.focus_exited.connect(func(): _ci2_save(ri, "name", _ci2_name_e.text))
	_ci2_grid.add_child(_ci2_name_e)
	## 枚举：transition/loop
	for col in ["transition", "loop"]:
		_ci2_grid.add_child(_shell_cls_v2.make_label({"transition": "接续 transition", "loop": "循环 loop"}[col], true, 11))
		var ob := OptionButton.new()
		for opt in _CH_ENUMS[col]:
			ob.add_item(opt if opt != "" else "（无）")
		var cur := str(row.get(col, "next" if col == "transition" else ""))
		var ci := _CH_ENUMS[col].find(cur)
		ob.select(ci if ci >= 0 else 0)
		ob.item_selected.connect(func(idx: int): _ci2_save(ri, col, _CH_ENUMS[col][idx]))
		_ci2_grid.add_child(ob)
	## order=数字
	_ci2_grid.add_child(_shell_cls_v2.make_label("流转序 order", true, 11))
	_ci2_order_s = SpinBox.new()
	_ci2_order_s.min_value = 0
	_ci2_order_s.max_value = 999
	_ci2_order_s.value = str(row.get("order", "1")).to_int() if str(row.get("order", "")).is_valid_int() else 1
	_ci2_order_s.value_changed.connect(func(val: float): _ci2_save(ri, "order", str(int(val))))
	_ci2_grid.add_child(_ci2_order_s)
	## midboss=勾选
	_ci2_grid.add_child(_shell_cls_v2.make_label("道中boss midboss", true, 11))
	var cb := CheckBox.new()
	cb.button_pressed = str(row.get("midboss", "")) != "" and str(row.get("midboss", "")) != "0"
	cb.toggled.connect(func(on: bool): _ci2_save(ri, "midboss", "1" if on else ""))
	_ci2_grid.add_child(cb)
	## enemypcs=数字
	_ci2_grid.add_child(_shell_cls_v2.make_label("出场数 enemypcs", true, 11))
	var ep := SpinBox.new()
	ep.min_value = 0
	ep.max_value = 99
	ep.value = str(row.get("enemypcs", "")).to_int() if str(row.get("enemypcs", "")).is_valid_int() else 0
	ep.value_changed.connect(func(val: float): _ci2_save(ri, "enemypcs", str(int(val)) if int(val) > 0 else ""))
	_ci2_grid.add_child(ep)
	## goto/skip=表达式框（保留文本——条件表达式）
	for col2 in [["goto", "跳转 goto"], ["skip", "跳过 skip"]]:
		_ci2_grid.add_child(_shell_cls_v2.make_label(col2[1], true, 11))
		var le := LineEdit.new()
		le.text = str(row.get(col2[0], ""))
		le.placeholder_text = "章ID|条件（如 章05|hit==0）"
		le.text_submitted.connect(func(t2: String): _ci2_save(ri, col2[0], t2))
		le.focus_exited.connect(func(): _ci2_save(ri, col2[0], le.text))
		_ci2_grid.add_child(le)
	## select/fix=文本（并列/混合定位器）
	for col3 in [["select", "抉择 select"], ["fix", "混合 fix"]]:
		_ci2_grid.add_child(_shell_cls_v2.make_label(col3[1], true, 11))
		var le2 := LineEdit.new()
		le2.text = str(row.get(col3[0], ""))
		le2.text_submitted.connect(func(t3: String): _ci2_save(ri, col3[0], t3))
		le2.focus_exited.connect(func(): _ci2_save(ri, col3[0], le2.text))
		_ci2_grid.add_child(le2)
	## 音乐/背景（专用选择器=余项待办——本轮文本+标签）
	for col4 in [["music_plan", "音乐方案（loop:120,240…）"], ["music_track", "音乐轨名"], ["music_start", "音乐起始"], ["background", "背景画面（.ogv/.png）"]]:
		_ci2_grid.add_child(_shell_cls_v2.make_label(col4[1], true, 11))
		var le3 := LineEdit.new()
		le3.text = str(row.get(col4[0], ""))
		le3.text_submitted.connect(func(t4: String): _ci2_save(ri, col4[0], t4))
		le3.focus_exited.connect(func(): _ci2_save(ri, col4[0], le3.text))
		_ci2_grid.add_child(le3)
	## chars=行编辑器（#10 核心——名:进:出:x,y:运动 分列）
	_ci2_grid.add_child(_shell_cls_v2.make_label("角色出场条目 chars", true, 11))
	var cwrap := VBoxContainer.new()
	cwrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ci2_chars = cwrap
	_ci2_grid.add_child(cwrap)
	_refresh_ci2_chars(ri)
	_ci2_grid.add_child(_shell_cls_v2.make_label("", false, 8))
	var addc := Button.new()
	addc.text = "＋ 出场条目"
	addc.focus_mode = Control.FOCUS_NONE
	addc.pressed.connect(_chars_add_row.bind(ri))
	_ci2_grid.add_child(addc)
	## 其余文本字段（boss_data/moves/触发器入口）
	for col5 in [["boss_data", "boss 数据"], ["moves", "运动关键帧（菱形手柄=余项待办）"]]:
		_ci2_grid.add_child(_shell_cls_v2.make_label(col5[1], true, 11))
		var le4 := LineEdit.new()
		le4.text = str(row.get(col5[0], ""))
		le4.text_submitted.connect(func(t5: String): _ci2_save(ri, col5[0], t5))
		le4.focus_exited.connect(func(): _ci2_save(ri, col5[0], le4.text))
		_ci2_grid.add_child(le4)
	_ci2_grid.add_child(_shell_cls_v2.make_label("触发器", true, 11))
	var tb := Button.new()
	tb.text = "打开触发器折叠编辑器（章节数据页）"
	tb.focus_mode = Control.FOCUS_NONE
	tb.pressed.connect(func(): _ws_pick("chapter"))
	_ci2_grid.add_child(tb)

func _refresh_ci2_chars(ri: int) -> void:
	if _ci2_chars == null or ri < 0 or ri >= _ch_rows.size():
		return
	for c in _ci2_chars.get_children():
		_ci2_chars.remove_child(c)
	var raw := str(_ch_rows[ri].get("chars", ""))
	var lines := raw.split(";", false)
	if lines.is_empty():
		var none := Label.new()
		none.text = "（无出场条目——＋新增）"
		none.add_theme_font_size_override("font_size", 10)
		_ci2_chars.add_child(none)
	for li in lines.size():
		var parts := lines[li].strip_edges().split(":")
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 3)
		_ci2_chars.add_child(hb)
		var nm := LineEdit.new()
		nm.text = parts[0] if parts.size() > 0 else ""
		nm.custom_minimum_size = Vector2(90, 0)
		nm.placeholder_text = "角色名"
		nm.text_submitted.connect(func(t: String): _chars_cell(ri, li, 0, t))
		nm.focus_exited.connect(func(): _chars_cell(ri, li, 0, nm.text))
		hb.add_child(nm)
		var ein := SpinBox.new()
		ein.min_value = 0
		ein.max_value = 99999
		ein.value = parts[1].to_float() if parts.size() > 1 and parts[1].is_valid_int() else 0
		ein.custom_minimum_size = Vector2(84, 0)
		ein.suffix = "进"
		ein.value_changed.connect(func(val: float): _chars_cell(ri, li, 1, str(int(val))))
		hb.add_child(ein)
		var eout := SpinBox.new()
		eout.min_value = 0
		eout.max_value = 99999
		eout.value = parts[2].to_float() if parts.size() > 2 and parts[2].is_valid_int() else 300
		eout.custom_minimum_size = Vector2(84, 0)
		eout.suffix = "出"
		eout.value_changed.connect(func(val: float): _chars_cell(ri, li, 2, str(int(val))))
		hb.add_child(eout)
		var xy := LineEdit.new()
		xy.text = parts[3] if parts.size() > 3 else ""
		xy.custom_minimum_size = Vector2(80, 0)
		xy.placeholder_text = "x,y"
		xy.text_submitted.connect(func(t: String): _chars_cell(ri, li, 3, t))
		xy.focus_exited.connect(func(): _chars_cell(ri, li, 3, xy.text))
		hb.add_child(xy)
		var mv := LineEdit.new()
		mv.text = parts[4] if parts.size() > 4 else ""
		mv.custom_minimum_size = Vector2(90, 0)
		mv.placeholder_text = "运动"
		mv.text_submitted.connect(func(t: String): _chars_cell(ri, li, 4, t))
		mv.focus_exited.connect(func(): _chars_cell(ri, li, 4, mv.text))
		hb.add_child(mv)
		var del := Button.new()
		del.text = "✕"
		del.focus_mode = Control.FOCUS_NONE
		del.pressed.connect(_chars_del_row.bind(ri, li))
		hb.add_child(del)

func _chars_cell(ri: int, li: int, cell: int, val: String) -> void:
	if ri < 0 or ri >= _ch_rows.size():
		return
	var lines := str(_ch_rows[ri].get("chars", "")).split(";", false)
	if li >= lines.size():
		return
	var parts := lines[li].strip_edges().split(":")
	while parts.size() < 5:
		parts.append("")
	parts[cell] = val
	lines[li] = ":".join(parts)
	_ch_rows[ri]["chars"] = ";".join(lines)
	_ci2_chain_touch(ri)

func _chars_add_row(ri: int) -> void:
	if ri < 0 or ri >= _ch_rows.size():
		return
	var raw := str(_ch_rows[ri].get("chars", ""))
	_ch_rows[ri]["chars"] = (raw + ";" if raw != "" else "") + "新角色:0:300:200,200:"
	_refresh_ci2_chars(ri)
	_ci2_chain_touch(ri)

func _chars_del_row(ri: int, li: int) -> void:
	if ri < 0 or ri >= _ch_rows.size():
		return
	var lines := str(_ch_rows[ri].get("chars", "")).split(";", false)
	if li >= lines.size():
		return
	var kept: PackedStringArray = []
	for i in lines.size():
		if i != li:
			kept.append(lines[i])
	_ch_rows[ri]["chars"] = ";".join(kept)
	_refresh_ci2_chars(ri)
	_ci2_chain_touch(ri)

func _ci2_save(ri: int, col: String, val: String) -> void:
	if ri < 0 or ri >= _ch_rows.size():
		return
	if str(_ch_rows[ri].get(col, "")) == val:
		return
	_ch_rows[ri][col] = val
	_ci2_chain_touch(ri)

func _ci2_chain_touch(ri: int) -> void:
	## 写副本后联动：块链刷新+状态栏（章节页「保存」落盘）
	if _chain_cv != null:
		_chain_cv.set_rows(_ch_rows)
		_chain_cv.select(ri)
	_set_status("章节 %s.%s 已写副本——章节页「保存」后落盘" % [_ch_rows[ri].get("id", ri), col]) if false else _set_status("已写章节副本——章节页「保存」后落盘")

var _ci2_name_e: LineEdit = null
var _ci2_order_s: SpinBox = null

func _warn_pkg_plugins(path: String, missing: Array[String]) -> void:'''
t = t.replace(old, new)
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('m153 editor ok')
