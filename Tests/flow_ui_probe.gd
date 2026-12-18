extends Node
## =============================================================
## flow_ui_probe —— 【流程 F2·作者 20261216】节点菜单窗口（作用范围）+角色/符卡/场地挂载区
## 真机视觉取证（带窗口 1152×648 默认窗；布局问题不许猜——截图逐张核对）。
## 环境变量：THX_LP_TAG=<标签>  THX_LP_DIR=res://Tests/_shots（工具启动的 Godot 写不了工作区外，
## 先存工程内再由外部转存）。临时 Characters.csv 经 CharaDB.CSV_OVERRIDE 重定向——零残留。
## 截：f2a 逻辑页工具条（范围下拉）｜f2b 操作菜单窗口（角色范围·选中 danmaku 看介绍）
##     f2c 触发器菜单窗口（章节范围）｜f2d 符卡页挂载区+旧格式只读+迁移钮
##     f2e 角色属性页右坞挂载区｜f2f 场地画布页右坞挂载区
## 【流程 F3 m205】f3a 代码块（如果{toast;循环{print}}否则{print}→bomb·选中块=右坞检查器）
##     f3b 拖放落点高亮（琥珀框+插入位）｜f3c 加高窗看完整嵌套块｜f3d 节点菜单窗口的「代码块」组
## 【m206 20261219】f3a/f3c=语句节点外观（括号槽+语块起点/终点圆环+终点线+顶部开口）；f3b=拖到
##     「语块终点」圆环的高亮；f4a 语句节点全家福（如果{toast;循环(选择器){print};warning}否则{print}
##     →当…时{extend}→bomb·选中 warning=琥珀框+检查面板黄色警告）｜f4b 菜单窗口「通用流程」组 warning
## 【m205 探针隔离】种子脚本写进 Tests/_tmp/f2ui_scripts 沙箱（FlowScriptStore.dir_override）。
## =============================================================
var _ed: Control = null
var _dir := ""
var _tag := "m203"
const TMP_DIR := "res://Tests/_tmp"
const SANDBOX := "Tests/_tmp/f2ui_scripts"
var _created: PackedStringArray = PackedStringArray()
var _tmp_files: PackedStringArray = PackedStringArray()

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))
	FlowScriptStore.dir_override = SANDBOX
	var env_dir := OS.get_environment("THX_LP_DIR").strip_edges()
	_dir = ProjectSettings.globalize_path(env_dir if env_dir != "" else "res://Tests/_shots")
	DirAccess.make_dir_recursive_absolute(_dir)
	_tag = OS.get_environment("THX_LP_TAG")
	if _tag == "":
		_tag = "m203"
	## 临时 Characters.csv（含 scripts 列——角色挂载区的数据源）
	var tmp_csv := TMP_DIR + "/f2ui_chara.csv"
	var fc := FileAccess.open(tmp_csv, FileAccess.WRITE)
	fc.store_string("Name,NameZH,scripts\nYoushio,晚汐,f2_ch_move;f2_ch_death\nReimuA,灵梦,\nMarisaA,魔理沙,\n")
	fc.close()
	_tmp_files.append(tmp_csv)
	CharaDB.CSV_OVERRIDE = tmp_csv
	var spells_bak: Array = GameGlobals.editor_spells.duplicate()
	var fr_bak: Array = []
	## 种子脚本
	var mk := func(p_name: String, preset: String, tparams: Dictionary, ops: Array) -> void:
		FlowScriptStore.write_graph(p_name, FlowGraph.nodes_from_script(FlowScript.make(p_name, preset, tparams, ops)))
		_created.append(p_name)
	mk.call("f2_ch_move", "movestart", {}, [{"op": "toast", "args": ["晚汐开始移动"]}, {"op": "setspeed", "args": ["", "y", "1.2", ""]}])
	mk.call("f2_ch_death", "deathrattle", {"弹幕事件选择器": "radius(120)"}, [{"op": "danmaku", "args": ["demo_aimed", "closest()"]}])
	mk.call("f2_sp_start", "spellstart", {}, [{"op": "svgresign", "args": ["0"]}, {"op": "playclips", "args": ["clip_Youshio_main_Youshio2"]}])
	mk.call("f2_sp_tick", "spelltick", {}, [{"op": "clean", "args": ["inspellrange"]}])
	mk.call("f2_fd_zone", "l_ticker", {}, [{"op": "toast", "args": ["在减速带内"]}])
	var ed_cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	_ed = ed_cls.new()
	_ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child.call_deferred(_ed)
	await _frames(8)
	get_window().min_size = Vector2i(1024, 600)
	get_window().size = Vector2i(1152, 648)
	await _frames(4)
	## 符卡工作集（挂载脚本 + 残留旧格式步骤）
	var sp := SpellData.new()
	sp.spell_name = "spell_classical"
	sp.scripts = "f2_sp_start;f2_sp_tick"
	sp.steps_start = [{"op": "svgresign", "arg": "", "params": "序号=0"}]
	sp.steps_tick = [{"op": "clean", "arg": "", "params": "inspellrange"}]
	GameGlobals.editor_spells = [sp]
	## —— f2a 逻辑页工具条 ——
	_ed._on_ws_selected("logic")
	await _frames(4)
	_ed._ng_demo()
	await _frames(3)
	## 选中触发器节点→右坞检查器（换预设按钮+介绍）
	var trig_id := ""
	for n0 in _ed._ng.nodes:
		if str((n0 as Dictionary).get("type", "")) == "trig":
			trig_id = str((n0 as Dictionary)["id"])
	_ed._ng.sel_id = trig_id
	_ed._ng.selection_changed.emit(_ed._ng.get_node_by_id(trig_id))
	_ed._ng.queue_redraw()
	_geom("logic")
	await _shot("f2a_logic_toolbar")
	## —— f3a 【流程 F3/m206】语句节点（如果/循环——括号+语块起点/终点圆环+顶部开口）：触发器→如果{toast;循环{print}}否则{print}→bomb ——
	var sc3 := FlowScript.make("f3_demo", "l_threshold", {"条件": "chaptertime>=60"}, [
		FlowScript.make_block("if", ["hp<50"], [
			{"op": "toast", "args": ["低血量"]},
			FlowScript.make_block("for", ["3"], [{"op": "print", "args": ["i"]}])],
			[{"op": "print", "args": ["满血"]}]),
		{"op": "bomb", "args": ["1"]}])
	var ns3: Array = FlowGraph.nodes_from_script(sc3)
	var ng3: Control = _ed._ng
	ng3.set_nodes(ns3)
	var blk3: Dictionary = {} ## 外层「如果」块（接续自触发器——嵌套的循环块不是它）
	var for3: Dictionary = {}
	var bomb3: Dictionary = {}
	var trig3: Dictionary = ns3[0]
	for n3 in ng3.nodes:
		if FlowGraph.is_block_node(n3):
			if str(((n3 as Dictionary)["params"][0] as Dictionary).get("from", "")) == str(trig3["id"]):
				blk3 = n3
			else:
				for3 = n3
		elif str((n3 as Dictionary).get("func_op", "")) == "bomb":
			bomb3 = n3
	trig3["pos"] = Vector2(2, 10)
	blk3["pos"] = Vector2(290, 10)
	FlowGraph.block_layout(ng3.nodes, blk3)
	bomb3["pos"] = Vector2(290.0 + FlowGraph.node_w(blk3, ng3.nodes) + 37.0, 10)
	ng3.sel_id = str(blk3["id"])
	ng3.selection_changed.emit(blk3)
	_ed._ng_on_graph_changed()
	_geom("f3")
	var rs3: Dictionary = FlowGraph.block_rects(ng3.nodes, blk3)
	print("F3UI_GEOM graph=%s block_frame=%s open=%s body=%s else=%s bomb=%s" % [str(ng3.size), str(rs3["frame"]), str(rs3["open"]), str(rs3["body"]), str(rs3["else"]), str(bomb3["pos"])])
	await _shot("f3a_block_if_for")
	## —— f3b 拖放落点高亮（m206）：拖「满血」节点悬在「则」语块的「终点」圆环上（圆环高亮=琥珀）——
	var else3: Array = FlowGraph.block_members(ng3.nodes, str(blk3["id"]), FlowGraph.PORT_ELSE)
	if not else3.is_empty():
		ng3._drag_node = str((else3[0] as Dictionary)["id"])
		ng3._drag_moved = true
		ng3._drop_at = ng3._end_ring(blk3, FlowGraph.PORT_BODY)
		ng3._drop_target = ng3._drop_target_at(ng3._drop_at)
		ng3.queue_redraw()
		await _shot("f3b_block_drop_hint")
		print("F3UI_DROP kind=%s port=%s" % [str(ng3._drop_target.get("kind", "")), str(ng3._drop_target.get("port", ""))])
		ng3._drag_node = ""
		ng3._drop_target = {}
		ng3.queue_redraw()
	## —— f3c 加高窗：看完整的嵌套块（默认窗 648 高放不下时向下裁切属正常）——
	get_window().size = Vector2i(1152, 900)
	await _frames(5)
	_geom("f3c")
	await _shot("f3c_block_tall")
	get_window().size = Vector2i(1152, 648)
	await _frames(5)
	## —— f3d 节点菜单窗口（章节范围）的「语句节点」组：选 for 看介绍 ——
	_ed._ng_open_picker("func", "chapter", func(_i: String): pass)
	await _frames(3)
	var pk3 := _last_picker()
	if pk3 != null:
		for i in pk3._items.size():
			if str(pk3._items[i]["name"]) == "for":
				pk3._sel = i
		pk3._show_detail()
		if pk3._sel >= 0 and pk3._sel < pk3._rows.size():
			pk3._list_sv.ensure_control_visible(pk3._rows[pk3._sel])
		await _frames(3)
	await _shot_inline(pk3, "f3d_picker_blocks")
	## —— f4 【m206】语句节点全家福：如果{toast;循环(选择器){print};warning}否则{print}→当…时{extend}→bomb；
	## 选中 warning 节点=琥珀框+检查面板黄色警告；加高窗看圆环/终点线/顶部开口 ——
	var sc4 := FlowScript.make("f4_demo", "l_threshold", {"条件": "chaptertime>=60"}, [
		FlowScript.make_block("if", ["hp<50"], [
			{"op": "toast", "args": ["低血量"]},
			FlowScript.make_block("for", ["enemies()"], [{"op": "print", "args": ["逐个"]}]),
			{"op": "warning", "args": ["这里以后要改成按残机数分支"]}],
			[{"op": "print", "args": ["满血"]}]),
		FlowScript.make_block("while", ["life<3"], [{"op": "extend", "args": ["1"]}]),
		{"op": "bomb", "args": ["1"]}])
	var ns4: Array = FlowGraph.nodes_from_script(sc4)
	for n4 in ns4:
		(n4 as Dictionary)["pos"] = ((n4 as Dictionary)["pos"] as Vector2) + Vector2(-38.0, -60.0)
	ng3.set_nodes(ns4)
	var warn4: Dictionary = {}
	var while4: Dictionary = {}
	for n5 in ng3.nodes:
		if str((n5 as Dictionary).get("func_op", "")) == "warning":
			warn4 = n5
		elif FlowGraph.is_block_node(n5) and FlowGraph.block_kind_of(n5) == "while":
			while4 = n5
	ng3.sel_id = str(warn4.get("id", ""))
	ng3.selection_changed.emit(warn4)
	_ed._ng_on_graph_changed()
	get_window().size = Vector2i(1152, 900)
	await _frames(5)
	_geom("f4")
	var rs4: Dictionary = FlowGraph.block_rects(ng3.nodes, while4)
	print("F4UI_GEOM while_frame=%s body=%s warn_ids=%s error_ids=%s" % [str(rs4["frame"]), str(rs4["body"]), str(ng3.warn_ids.keys()), str(ng3.error_ids.keys())])
	await _shot("f4a_stmt_while_warning")
	var sv4: ScrollContainer = ng3.get_parent() if ng3.get_parent() is ScrollContainer else null
	if sv4 != null and not while4.is_empty():
		sv4.scroll_horizontal = maxi(0, int((while4["pos"] as Vector2).x) - 60)
		await _frames(4)
		await _shot("f4a2_stmt_while_scrolled")
		sv4.scroll_horizontal = 0
		await _frames(2)
	get_window().size = Vector2i(1152, 648)
	await _frames(5)
	## —— f4b 节点菜单窗口（角色范围）的「通用流程」组：选 warning 看介绍 ——
	_ed._ng_open_picker("func", "chara", func(_i: String): pass)
	await _frames(3)
	var pk4 := _last_picker()
	if pk4 != null:
		for i in pk4._items.size():
			if str(pk4._items[i]["name"]) == "warning":
				pk4._sel = i
		pk4._show_detail()
		if pk4._sel >= 0 and pk4._sel < pk4._rows.size():
			pk4._list_sv.ensure_control_visible(pk4._rows[pk4._sel])
		await _frames(3)
	await _shot_inline(pk4, "f4b_picker_warning")
	## —— f2b 操作菜单窗口（角色范围·选中 danmaku）——
	_ed._ng_open_picker("func", "chara", func(_i: String): pass)
	await _frames(3)
	var pk := _last_picker()
	if pk != null:
		var sel_i := -1
		for i in pk._items.size():
			if str(pk._items[i]["name"]) == "danmaku":
				pk._sel = i
				sel_i = i
		pk._show_detail()
		if sel_i >= 0:
			pk._list_sv.ensure_control_visible(pk._rows[sel_i])
		await _frames(3)
		print("F2UI_PICKER func size=%s pos=%s items=%d visible=%s" % [str(pk.size), str(pk.position), pk._items.size(), str(pk.visible)])
	await _shot_screen("f2b_real_popup") ## 屏幕级抓屏（含嵌入式子窗口）
	await _shot_inline(pk, "f2b_picker_func_chara") ## 嵌入式子窗口不进视口截图→内容层临时挂内联面板取证
	if pk != null:
		pk.hide()
	## —— f2c 触发器菜单窗口（章节范围·选中 l_threshold）——
	_ed._ng_open_picker("trig", "chapter", func(_i: String): pass)
	await _frames(3)
	var pkt := _last_picker()
	if pkt != null:
		for i in pkt._items.size():
			if str(pkt._items[i]["name"]) == "l_threshold":
				pkt._sel = i
		pkt._show_detail()
		await _frames(3)
		print("F2UI_PICKER trig size=%s pos=%s items=%d" % [str(pkt.size), str(pkt.position), pkt._items.size()])
	await _shot_inline(pkt, "f2c_picker_trig_chapter")
	if pkt != null:
		pkt.hide()
	## —— f2d 符卡页 ——
	_ed._show_main_page("spell")
	await _frames(4)
	_ed._spell_sel = 0
	_ed._refresh_spell_detail()
	await _frames(3)
	await _shot("f2d_spell_page")
	## —— f2e 角色属性页右坞（挂载区+旧格式 CHARFLOW 提示行）——
	_ed._on_ws_selected("chara")
	if _ed._pages.has("chara"):
		_ed._ws_pick("chara")
	await _frames(4)
	_ed._select_chara("Youshio")
	await _frames(3)
	var rd: Control = _ed._shell_v2.right_dock()
	print("F2UI_RTAB chara dock_w=%.0f dock_min=%s" % [rd.size.x, str(rd.get_combined_minimum_size())])
	_print_mount_sec("chara")
	await _shot("f2e_chara_dock")
	## —— f2f 场地画布页右坞（规则挂载区）——
	fr_bak = _ed._fr_rows.duplicate(true)
	_ed._fr_rows = [{"id": "slowzone", "tag": "减速带", "chara": "1", "danmaku": "0", "box": "0,250,400,400", "sattle": "",
		"mutual": "", "require": "", "ops": "", "multi": "", "overwrite": "", "scripts": "f2_fd_zone"}]
	_ed._on_ws_selected("field")
	await _frames(4)
	_ed._fc_sel = 0
	_ed._refresh_fc_fields()
	await _frames(3)
	var rd2: Control = _ed._shell_v2.right_dock()
	print("F2UI_RTAB field dock_w=%.0f dock_min=%s" % [rd2.size.x, str(rd2.get_combined_minimum_size())])
	_print_mount_sec("field")
	await _shot("f2f_field_dock")
	_ed._fr_rows = fr_bak
	## 清理
	for fn in _created:
		if FlowScriptStore.exists(fn):
			FlowScriptStore.delete(fn)
	for tf in _tmp_files:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tf))
	GameGlobals.editor_spells = spells_bak
	CharaDB.CSV_OVERRIDE = ""
	FlowScriptStore.dir_override = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://" + SANDBOX))
	print("F2UI_DONE dir=%s" % _dir)
	get_tree().quit(0)

func _last_picker() -> PopupPanel:
	var out: PopupPanel = null
	for c in _ed.get_children():
		if c is PopupPanel and str((c as PopupPanel).get_script().resource_path).ends_with("flow_node_picker.gd"):
			out = c
	return out

## 菜单窗口=嵌入式子窗口（Viewport 贴图不含子窗口层）——把它的内容层临时挂到一个同尺寸的内联面板上截图
func _shot_inline(pk: PopupPanel, label: String) -> void:
	if pk == null or pk.get_child_count() == 0:
		await _shot(label)
		return
	var content: Control = pk.get_child(0)
	var overlay := PanelContainer.new()
	overlay.custom_minimum_size = Vector2(700, 470)
	overlay.position = Vector2((1152.0 - 700.0) / 2.0, (648.0 - 470.0) / 2.0)
	_ed.add_child(overlay)
	pk.remove_child(content)
	overlay.add_child(content)
	await _frames(3)
	await _shot(label)
	overlay.remove_child(content)
	pk.add_child(content)
	overlay.queue_free()
	pk.hide()

## 挂载区几何（标题/下拉/加钮/行的全局矩形 vs 右坞内宽——查横向溢出）
func _print_mount_sec(kind: String) -> void:
	var sec: Control = _ed.find_child("MountSec_" + kind, true, false)
	if sec == null:
		print("F2UI_SEC %s 未找到" % kind)
		return
	var rd: Control = _ed._shell_v2.right_dock()
	var head: Control = sec.get_child(1)
	var rows: Control = sec.get_child(2)
	print("F2UI_SEC %s sec=%s min=%s head=%s pick=%s add=%s rows=%s dock=%s" % [kind, str(sec.get_global_rect()), str(sec.get_combined_minimum_size()), str(head.get_global_rect()), str(head.get_child(0).get_global_rect()), str(head.get_child(1).get_global_rect()), str(rows.get_global_rect()), str(rd.get_global_rect())])

## 屏幕级抓屏裁到编辑器窗口区域——嵌入式子窗口（菜单窗口）只在真实窗口层可见
func _shot_screen(label: String) -> void:
	await _frames(2)
	var scr := DisplayServer.window_get_current_screen(get_window().get_window_id())
	var img := DisplayServer.screen_get_image(scr)
	if img == null or img.is_empty():
		print("F2UI_SCREEN_FAIL %s" % label)
		return
	var wr := Rect2i(get_window().position, get_window().size)
	wr = wr.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(wr).save_png(_dir + "/" + _tag + "_" + label + ".png")
	print("F2UI_SCREEN %s rect=%s" % [label, str(wr)])

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _geom(label: String) -> void:
	var ng: Control = _ed._ng
	var rd: Control = _ed._shell_v2.right_dock()
	var bc: Control = _ed._shell_v2.bottom_dock()
	var tb: Control = ng.get_parent().get_child(1) if not (ng.get_parent() is ScrollContainer) else ng.get_parent().get_parent().get_child(1)
	var sv: ScrollContainer = ng.get_parent() if ng.get_parent() is ScrollContainer else null
	print("F2UI_GEOM %s win=%s graph=%s toolbar2=%s min=%s right_dock_w=%.0f bottom_dock_h=%.0f scroll=%s hmax=%d vmax=%d" % [
		label, str(get_window().size), str(ng.size), str(tb.size), str(tb.get_combined_minimum_size()), rd.size.x, bc.size.y,
		str(sv.size) if sv != null else "无", sv.get_h_scroll_bar().max_value if sv != null else 0, sv.get_v_scroll_bar().max_value if sv != null else 0])

func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir + "/" + _tag + "_" + label + ".png")
	print("F2UI_SHOT %s" % label)
