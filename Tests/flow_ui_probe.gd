extends Node
## =============================================================
## flow_ui_probe —— 【流程 F2·作者 20261216】节点菜单窗口（作用范围）+角色/符卡/场地挂载区
## 真机视觉取证（带窗口 1152×648 默认窗；布局问题不许猜——截图逐张核对）。
## 环境变量：THX_LP_TAG=<标签>  THX_LP_DIR=res://Tests/_shots（工具启动的 Godot 写不了工作区外，
## 先存工程内再由外部转存）。临时 Characters.csv 经 CharaDB.CSV_OVERRIDE 重定向——零残留。
## 截：f2a 逻辑页工具条（范围下拉）｜f2b 操作菜单窗口（角色范围·选中 danmaku 看介绍）
##     f2c 触发器菜单窗口（章节范围）｜f2d 符卡页挂载区+旧格式只读+迁移钮
##     f2e 角色属性页右坞挂载区｜f2f 场地画布页右坞挂载区
## =============================================================
var _ed: Control = null
var _dir := ""
var _tag := "m203"
const TMP_DIR := "res://Tests/_tmp"
var _created: PackedStringArray = PackedStringArray()
var _tmp_files: PackedStringArray = PackedStringArray()

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP_DIR))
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
	var tb: Control = ng.get_parent().get_child(1)
	print("F2UI_GEOM %s win=%s graph=%s toolbar2=%s min=%s right_dock_w=%.0f bottom_dock_h=%.0f" % [
		label, str(get_window().size), str(ng.size), str(tb.size), str(tb.get_combined_minimum_size()), rd.size.x, bc.size.y])

func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir + "/" + _tag + "_" + label + ".png")
	print("F2UI_SHOT %s" % label)
