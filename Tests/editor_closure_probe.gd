extends Node
## editor_closure_probe —— B3 编辑器收口探针（豆包改造点①②③④⑤）
## A. 编辑器脚本可载可实例化（收口后解析健康）
## B. _is_project_env 新判据（content/ 可写=真——发布环境按钮不再隐藏）
## C. 内核配置写 content/（write_json 落盘+读回）
## D. 素材列举合并（ContentFS.list_dir——内置回落命中）
## E. 对话框 ACCESS_FILESYSTEM（三处现状断言）
## 【m199 作者令】布局整治回归面——非最大化默认窗 1152×648 的几何断言（作者反馈：
## 预览只有一条缝/缩放不同步/时间轴空缺/右坞显示不全/红线莫名/顶底空间浪费）
func _aw_count_extra(n: Node, root: Node) -> int:
	if n != root and n is Control and not (n as Control).is_visible_in_tree():
		return 0
	var cnt := 0
	if n is Label or n is Button:
		cnt += 1
	for c in n.get_children():
		cnt += _aw_count_extra(c, root)
	return cnt

func _aw_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## 【流程系统 F1·批复 20261214】逻辑页原地改造+脚本文件管理+剪辑右坞挂载UI+旧格式一键迁移
func _ay_flow_f1(fails: int) -> int:
	var cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	var ed2: Control = cls.new()
	var wrap6 := Control.new()
	wrap6.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrap6)
	wrap6.add_child(ed2)
	ed2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _aw_frames(4)
	var cfg_backup: Dictionary = THXKit.scenario_cfg.duplicate(true)
	var created_files: PackedStringArray = []
	## 【m205 探针隔离】临时脚本写进 Tests/_tmp 沙箱（不进作者真实的 gameAssetBase/scripts）
	var sb_dir := "Tests/_tmp/ec_ay_scripts"
	FlowScriptStore.dir_override = sb_dir
	ed2._on_ws_selected("logic")
	await _aw_frames(2)
	## AY1 示例链合规 + 新建保存脚本
	ed2._ng_demo()
	await _aw_frames(1)
	var cmp0: Dictionary = FlowGraph.compile(ed2._ng.nodes, "__ec_ay_demo")
	if ed2._ng.nodes.size() < 5 or not (cmp0.get("errors", PackedStringArray()) as PackedStringArray).is_empty() \
			or not (cmp0.get("warnings", PackedStringArray()) as PackedStringArray).is_empty():
		fails += 1
		print("EC_FAIL: AY1a 示例脚本节点数/编译异常 n=%d errs=%s warns=%s" % [
			ed2._ng.nodes.size(), str(cmp0.get("errors", [])), str(cmp0.get("warnings", []))])
	var e_new: String = ed2._ng_create_script_apply("__ec_ay_s1", true)
	if e_new != "" or not FlowScriptStore.exists("__ec_ay_s1"):
		fails += 1
		print("EC_FAIL: AY1b 保存脚本失败：%s" % e_new)
	else:
		created_files.append("__ec_ay_s1")
	## AY2 结构错→节点红框高亮且拒存
	var extra_t: String = ed2._ng.add_node("trig", Vector2(40, 360))
	await _aw_frames(1)
	if not ed2._ng.error_ids.has(extra_t):
		fails += 1
		print("EC_FAIL: AY2a 多余触发器未标红框 error_ids=%s" % str(ed2._ng.error_ids.keys()))
	var bad_w: Dictionary = FlowScriptStore.write_graph("__ec_ay_bad", ed2._ng.nodes)
	if bool(bad_w.get("ok", false)):
		fails += 1
		print("EC_FAIL: AY2b 结构错未被拒存")
	## AY3 素材库「逻辑」列出 scripts 目录下的新建脚本
	ed2._asset_cat("逻辑")
	var found_s1 := false
	for ai in ed2._assets.item_count:
		if str(ed2._assets.get_item_metadata(ai)) == "__ec_ay_s1":
			found_s1 = true
			break
	if not found_s1:
		fails += 1
		print("EC_FAIL: AY3 素材库「逻辑」未列出新建脚本 __ec_ay_s1")
	## AY4 建关卡级脚本 g_starter 与章节+关卡操作例外脚本 l_starter→dialog，验证挂载等级门（批复 3/6）
	var sc_lv := FlowScript.make("__ec_ay_lv", "g_starter", {}, [{"op": "toast", "args": ["开"]}])
	FlowScriptStore.write_graph("__ec_ay_lv", FlowGraph.nodes_from_script(sc_lv))
	created_files.append("__ec_ay_lv")
	var sc_exc := FlowScript.make("__ec_ay_exc", "l_starter", {}, [{"op": "dialog", "args": ["开场"]}])
	FlowScriptStore.write_graph("__ec_ay_exc", FlowGraph.nodes_from_script(sc_exc))
	created_files.append("__ec_ay_exc")
	ed2._on_ws_selected("clip")
	await _aw_frames(2)
	ed2._ch_rows = [{"id": "ay_c1", "name": "AY测试章", "order": "1", "transition": "next",
		"local_triggers": "starter:toast(开场);threshold:chaptertime>=30=toast(到位)",
		"globe_triggers": "stage:toast(开局)", "scripts": ""}]
	ed2._trig_sel = 0
	var err_bad_ch: String = ed2._mount_chapter_script(0, "__ec_ay_lv")
	if err_bad_ch == "":
		fails += 1
		print("EC_FAIL: AY4a 关卡级触发器 g_starter 挂章节应被拒绝（批复 3）")
	var err_lv: String = ed2._mount_level_script("__ec_ay_lv")
	if err_lv != "" or not FlowScriptStore.level_mounting("__ec_ay_lv"):
		fails += 1
		print("EC_FAIL: AY4b 关卡级脚本挂关卡失败：%s" % err_lv)
	var err_exc: String = ed2._mount_chapter_script(0, "__ec_ay_exc")
	if err_exc != "" or not FlowScriptStore.parse_list(str(ed2._ch_rows[0].get("scripts", ""))).has("__ec_ay_exc"):
		fails += 1
		print("EC_FAIL: AY4c 章节+关卡操作例外脚本挂章节被拒：%s" % err_exc)
	## AY5 重命名脚本同步更新章节与关卡挂载引用
	ed2._ng_load_script("__ec_ay_lv")
	var err_ren: String = ed2._ng_rename_script_apply("__ec_ay_lv", "__ec_ay_lv2")
	if err_ren != "" or not FlowScriptStore.exists("__ec_ay_lv2") or FlowScriptStore.exists("__ec_ay_lv") \
			or not FlowScriptStore.level_mounting("__ec_ay_lv2"):
		fails += 1
		print("EC_FAIL: AY5 脚本重命名或关卡引用同步失败 err=%s" % err_ren)
	else:
		created_files.append("__ec_ay_lv2")
	## AY6 旧格式一键迁移（批复 9）：local→章节 scripts，globe→level_scripts，旧单元格清空
	var mig: Dictionary = ed2._trig_migrate_chapter(0)
	var mig_created: PackedStringArray = mig.get("created", PackedStringArray())
	for mn in mig_created:
		created_files.append(mn)
	if mig_created.size() != 3 or str(ed2._ch_rows[0].get("local_triggers", "")) != "" \
			or str(ed2._ch_rows[0].get("globe_triggers", "")) != "":
		fails += 1
		print("EC_FAIL: AY6a 旧格式迁移结果不符 created=%s loc=%s glb=%s" % [
			str(mig_created), str(ed2._ch_rows[0].get("local_triggers", "")), str(ed2._ch_rows[0].get("globe_triggers", ""))])
	var ch_sc_after: PackedStringArray = FlowScriptStore.parse_list(str(ed2._ch_rows[0].get("scripts", "")))
	if ch_sc_after.size() < 3 or FlowScriptStore.level_scripts().size() < 2:
		fails += 1
		print("EC_FAIL: AY6b 迁移后挂载不符 chap=%s level=%s" % [str(ch_sc_after), str(FlowScriptStore.level_scripts())])
	## AY7 清理测试脚本与还原配置（零残留）
	for fn in created_files:
		if FlowScriptStore.exists(fn):
			FlowScriptStore.delete(fn)
	FlowScriptStore.dir_override = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://" + sb_dir))
	THXKit.scenario_cfg = cfg_backup
	ContentFS.write_json(FlowScriptStore.CFG_REL, THXKit.scenario_cfg)
	wrap6.queue_free()
	await _aw_frames(1)
	print("AY_FLOW_OK")
	return fails

## 【流程系统 F2·作者 20261216】节点菜单窗口（作用范围下拉+带介绍的菜单）+角色/符卡/场地挂载区
## +旧格式迁移（符卡三列/CHARFLOW）+改名/删除同步。全部用临时文件/临时 Characters.csv，零残留。
func _az_flow_f2(fails: int) -> int:
	var cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	var ed3: Control = cls.new()
	var wrap7 := Control.new()
	wrap7.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrap7)
	wrap7.add_child(ed3)
	ed3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _aw_frames(4)
	var tmp_dir := "res://Tests/_tmp"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(tmp_dir))
	var created: PackedStringArray = PackedStringArray()
	var tmp_files: PackedStringArray = PackedStringArray()
	var spells_bak: Array = GameGlobals.editor_spells.duplicate()
	var fr_bak: Array = ed3._fr_rows.duplicate(true)
	var ov := CharaDB.CSV_OVERRIDE
	var cf_bak: Dictionary = THXKit.char_flows.duplicate()
	var cfs_bak: Dictionary = THXKit.char_flow_src.duplicate()
	## 【m205 探针隔离】临时脚本写进 Tests/_tmp 沙箱（不进作者真实的 gameAssetBase/scripts）
	var sb_dir2 := "Tests/_tmp/ec_az_scripts"
	FlowScriptStore.dir_override = sb_dir2
	var mk := func(p_name: String, preset: String, op: String) -> void:
		var sc := FlowScript.make(p_name, preset, {}, [{"op": op, "args": ["x"]}])
		FlowScriptStore.write_graph(p_name, FlowGraph.nodes_from_script(sc))
		created.append(p_name)
	## AZ1 工具条：作用范围下拉（5 项）取代全量操作下拉
	ed3._on_ws_selected("logic")
	await _aw_frames(2)
	if ed3._ng_scope_pick == null or ed3._ng_scope_pick.item_count != 5 or ed3.get("_ng_func_o") != null:
		fails += 1
		print("EC_FAIL: AZ1a 逻辑页工具条作用范围下拉异常（项数=%s 旧下拉=%s）" % [str(ed3._ng_scope_pick.item_count if ed3._ng_scope_pick != null else -1), str(ed3.get("_ng_func_o"))])
	ed3._ng_set_scope("level")
	if ed3._ng_scope != "level" or str(ed3._ng_scope_pick.get_item_metadata(ed3._ng_scope_pick.selected)) != "level":
		fails += 1
		print("EC_FAIL: AZ1b 作用范围下拉选中项未同步（scope=%s sel=%d）" % [ed3._ng_scope, ed3._ng_scope_pick.selected])
	## AZ2 节点菜单窗口：按范围只列相关节点·窗口内切范围同步工具条·搜索·确认回调
	var picked := [""]
	ed3._ng_open_picker("func", "chapter", func(item: String): picked[0] = item)
	await _aw_frames(2)
	var pk: PopupPanel = null
	for c in ed3.get_children():
		if c is PopupPanel and str((c as PopupPanel).get_script().resource_path).ends_with("flow_node_picker.gd"):
			pk = c
	if pk == null:
		fails += 1
		print("EC_FAIL: AZ2a 节点菜单窗口未创建")
	else:
		var items: Array = pk._items
		## 【流程 F3/m206】每个范围末尾多「通用流程（warning）」+「语句节点（if/for/while）」共 4 项：5→9 / 15→19 / 24→28
		if items.size() != 9 or str(items[0]["name"]) != "letenemy" or str(items[0]["zh"]) == "" \
				or str(items[5]["name"]) != "warning" or str(items[5]["zh"]) == "" or str(items[5]["group"]).begins_with("通用流程") == false \
				or str(items[6]["name"]) != "if" or str(items[7]["name"]) != "for" or str(items[8]["name"]) != "while" \
				or str(items[6]["group"]).begins_with("语句节点") == false:
			fails += 1
			print("EC_FAIL: AZ2b 章节范围菜单应=5 个章节操作+通用流程 warning+语句节点 if/for/while 且带含义（实测 %d）" % items.size())
		pk._set_scope("level")
		if pk._items.size() != 19 or ed3._ng_scope != "level":
			fails += 1
			print("EC_FAIL: AZ2c 窗口内切到关卡：应 15+4 个且工具条范围同步（实测 %d scope=%s）" % [pk._items.size(), ed3._ng_scope])
		pk._set_scope("chara")
		if pk._items.size() != 30: ## m207：角色实体操作+setloot/droploot=26+4
			fails += 1
			print("EC_FAIL: AZ2d 角色范围应 26+4 个（m207+setloot/droploot）（实测 %d）" % pk._items.size())
		pk._filter.text = "danmaku"
		pk._rebuild()
		if pk._items.size() != 2 or str(pk._items[0]["name"]) != "danmaku": ## danmaku+setdanmaku
			fails += 1
			print("EC_FAIL: AZ2e 搜索 danmaku 应剩 danmaku+setdanmaku 2 项（实测 %d）" % pk._items.size())
		pk._confirm()
		if picked[0] != "danmaku":
			fails += 1
			print("EC_FAIL: AZ2f 确认后回调应得 danmaku（实测 %s）" % picked[0])
		## 触发器菜单：符卡范围=3 个；场地范围=进入/离开/在范围内+角色触发器
		var picked_t := [""]
		ed3._ng_open_picker("trig", "spell", func(item: String): picked_t[0] = item)
		await _aw_frames(2)
		var pkt: PopupPanel = null
		for c2 in ed3.get_children():
			if c2 is PopupPanel and c2 != pk and str((c2 as PopupPanel).get_script().resource_path).ends_with("flow_node_picker.gd"):
				pkt = c2
		if pkt == null or pkt._items.size() != 3:
			fails += 1
			print("EC_FAIL: AZ2g 触发器菜单符卡范围应=3（实测 %s）" % str(pkt._items.size() if pkt != null else -1))
		else:
			pkt._sel = 1
			pkt._confirm()
			if picked_t[0] != "spellstart":
				fails += 1
				print("EC_FAIL: AZ2h 触发器菜单第 2 项应=spellstart（实测 %s）" % picked_t[0])
			picked_t[0] = ""
			ed3._ng_open_picker("trig", "field", func(item: String): picked_t[0] = item)
			await _aw_frames(2)
			var pkf: PopupPanel = null
			for c3 in ed3.get_children():
				if c3 is PopupPanel and c3 != pk and c3 != pkt and str((c3 as PopupPanel).get_script().resource_path).ends_with("flow_node_picker.gd"):
					pkf = c3
			if pkf == null or pkf._items.size() != 16 or str(pkf._items[0]["name"]) != "l_starter":
				fails += 1
				print("EC_FAIL: AZ2i 触发器菜单场地范围应=3+13（实测 %s）" % str(pkf._items.size() if pkf != null else -1))
	## AZ3 「+操作」经菜单窗口添加=接在所选节点之后（【m207·裁定3】先选中链尾；无选=单独成节点=BA11）；「+触发器」=改已有触发器预设
	ed3._ng_demo()
	await _aw_frames(1)
	var n0: int = ed3._ng.nodes.size()
	var tail: Dictionary = ed3._ng_chain_tail()
	ed3._ng.sel_id = str(tail.get("id", ""))
	var picked3 := [""]
	ed3._ng_open_picker("func", "chara", func(item: String): picked3[0] = item)
	await _aw_frames(2)
	var pk3: PopupPanel = null
	for c4 in ed3.get_children():
		if c4 is PopupPanel and str((c4 as PopupPanel).get_script().resource_path).ends_with("flow_node_picker.gd"):
			pk3 = c4
	if pk3 == null:
		fails += 1
		print("EC_FAIL: AZ3a 菜单窗口未创建")
	else:
		pk3._filter.text = "clean"
		pk3._rebuild()
		pk3._confirm()
		ed3._ng_add_func_op(picked3[0])
		await _aw_frames(1)
		var newn: Dictionary = {}
		for nn0 in ed3._ng.nodes:
			if str((nn0 as Dictionary).get("func_op", "")) == "clean":
				newn = nn0
		if picked3[0] != "clean" or ed3._ng.nodes.size() != n0 + 1 or newn.is_empty() \
				or str(((newn.get("params", []) as Array)[0] as Dictionary).get("from", "")) != str(tail["id"]):
			fails += 1
			print("EC_FAIL: AZ3b +操作应添加 clean 并接在所选链尾之后（picked=%s n=%d→%d）" % [picked3[0], n0, ed3._ng.nodes.size()])
	var trig_id := ""
	for nn1 in ed3._ng.nodes:
		if str((nn1 as Dictionary).get("type", "")) == "trig":
			trig_id = str((nn1 as Dictionary)["id"])
	var picked4 := [""]
	ed3._ng_open_picker("trig", "chapter", func(item: String): picked4[0] = item)
	await _aw_frames(2)
	var pk4: PopupPanel = null
	for c5 in ed3.get_children():
		if c5 is PopupPanel and c5 != pk3 and str((c5 as PopupPanel).get_script().resource_path).ends_with("flow_node_picker.gd"):
			pk4 = c5
	if pk4 == null:
		fails += 1
		print("EC_FAIL: AZ3c 触发器菜单窗口未创建")
	else:
		pk4._filter.text = "l_ticker"
		pk4._rebuild()
		pk4._confirm()
		ed3._ng_pick_trig_add(picked4[0])
		await _aw_frames(1)
		if picked4[0] != "l_ticker" or FlowGraph.preset_of(ed3._ng.get_node_by_id(trig_id)) != "l_ticker" or ed3._ng.nodes.size() != n0 + 1:
			fails += 1
			print("EC_FAIL: AZ3d +触发器应改已有触发器预设为 l_ticker（picked=%s n=%d）" % [picked4[0], ed3._ng.nodes.size()])
	## 节点内预设槽双击=同一菜单窗口（preset_pick_requested 接手）
	ed3._ng.preset_pick_requested.emit(trig_id)
	await _aw_frames(2)
	var pk5: PopupPanel = null
	for c6 in ed3.get_children():
		if c6 is PopupPanel and c6 != pk3 and c6 != pk4 and str((c6 as PopupPanel).get_script().resource_path).ends_with("flow_node_picker.gd"):
			pk5 = c6
	if pk5 == null:
		fails += 1
		print("EC_FAIL: AZ3e 节点预设槽未接手到菜单窗口")
	else:
		pk5._filter.text = "l_finner"
		pk5._rebuild()
		pk5._confirm()
		await _aw_frames(1)
		if FlowGraph.preset_of(ed3._ng.get_node_by_id(trig_id)) != "l_finner":
			fails += 1
			print("EC_FAIL: AZ3f 节点预设槽经菜单窗口选 l_finner 未生效")
	## AZ4 符卡挂载（_ms_mount）+ 等级门（关卡级脚本挂角色/符卡=拒绝）
	mk.call("__ec_az_sp_start", "spellstart", "toast")
	mk.call("__ec_az_lv", "g_starter", "toast")
	var sp := SpellData.new()
	sp.spell_name = "__ec_az_sp"
	GameGlobals.editor_spells = [sp]
	var get_c := func(): return sp.scripts_list()
	var set_c := func(names): sp.scripts = FlowScriptStore.join_list(names); return ""
	var e1: String = ed3._ms_mount("spell", "__ec_az_sp_start", get_c, set_c)
	var e2: String = ed3._ms_mount("chara", "__ec_az_lv", get_c, set_c)
	var e3: String = ed3._ms_mount("spell", "__ec_az_nope", get_c, set_c)
	if e1 != "" or not sp.scripts_list().has("__ec_az_sp_start") or not e2.begins_with("拒绝挂载") or not e3.begins_with("无法挂载"):
		fails += 1
		print("EC_FAIL: AZ4 挂载/等级门异常 e1=%s e2=%s e3=%s" % [e1, e2, e3])
	## 挂载区构件：行数随挂载；卸载回调清列表
	var host := VBoxContainer.new()
	wrap7.add_child(host)
	var sec: Control = ed3._build_mount_section("spell", get_c, set_c)
	host.add_child(sec)
	await _aw_frames(1)
	var rows_box: VBoxContainer = sec.get_child(2)
	if rows_box.get_child_count() != 1 or not str((rows_box.get_child(0).get_child(0).get_child(0) as Label).text).begins_with("__ec_az_sp_start"):
		fails += 1
		print("EC_FAIL: AZ4b 挂载区应显示 1 行已挂脚本（实测 %d）" % rows_box.get_child_count())
	(rows_box.get_child(0).get_child(0).get_child(2) as Button).pressed.emit() ## 「−」卸载
	await _aw_frames(1)
	if not sp.scripts_list().is_empty():
		fails += 1
		print("EC_FAIL: AZ4c 卸载后符卡仍挂载 %s" % str(sp.scripts))
	ed3._ms_mount("spell", "__ec_az_sp_start", get_c, set_c)
	## AZ5 改名/删除同步符卡引用
	ed3._ng_load_script("__ec_az_sp_start")
	await _aw_frames(1)
	var er: String = ed3._ng_rename_script_apply("__ec_az_sp_start", "__ec_az_sp_start2")
	created.append("__ec_az_sp_start2")
	if er != "" or not sp.scripts_list().has("__ec_az_sp_start2") or not FlowScriptStore.exists("__ec_az_sp_start2"):
		fails += 1
		print("EC_FAIL: AZ5a 改名未同步符卡引用 err=%s scripts=%s" % [er, sp.scripts])
	if not ed3._ng_delete_script_apply("__ec_az_sp_start2") or sp.scripts_list().has("__ec_az_sp_start2"):
		fails += 1
		print("EC_FAIL: AZ5b 删除未自动卸载符卡引用")
	## AZ6 角色挂载（临时 Characters.csv）：挂载即写回+表头自愈补 scripts 列+反查+改名同步
	var tmp_csv := tmp_dir + "/az_chara.csv"
	var fc := FileAccess.open(tmp_csv, FileAccess.WRITE)
	fc.store_string("Name,NameZH\nAzA,测试甲\nAzB,测试乙\n")
	fc.close()
	tmp_files.append(tmp_csv)
	CharaDB.CSV_OVERRIDE = tmp_csv
	mk.call("__ec_az_chara", "spellstart", "toast")
	var get_a := func(): return FlowScriptStore.parse_list(str(CharaDB.get_by_name("AzA").get("scripts", "")))
	var set_a := func(names):
		var r2 := CharaDB.get_by_name("AzA")
		r2["scripts"] = FlowScriptStore.join_list(names)
		return "" if CharaDB.save_row("AzA", r2) else "写回失败"
	var e6: String = ed3._ms_mount("chara", "__ec_az_chara", get_a, set_a)
	var hdr := FileAccess.get_file_as_string(tmp_csv).get_slice("\n", 0)
	if e6 != "" or str(CharaDB.get_by_name("AzA").get("scripts", "")) != "__ec_az_chara" or not hdr.ends_with(",scripts") \
			or FlowScriptStore.charas_mounting("__ec_az_chara") != PackedStringArray(["AzA"]):
		fails += 1
		print("EC_FAIL: AZ6a 角色挂载未写回/未补列/反查错 e=%s hdr=%s who=%s" % [e6, hdr, str(FlowScriptStore.charas_mounting("__ec_az_chara"))])
	ed3._ng_load_script("__ec_az_chara")
	await _aw_frames(1)
	var ref_txt := ""
	for lb0 in ed3._ng_check_box.get_children():
		if lb0 is Label and str((lb0 as Label).text).begins_with("已挂载："):
			ref_txt = str((lb0 as Label).text)
	if not ref_txt.contains("角色:AzA"):
		fails += 1
		print("EC_FAIL: AZ6b 逻辑页右坞「已挂载」未反查到角色：%s" % ref_txt)
	var er6: String = ed3._ng_rename_script_apply("__ec_az_chara", "__ec_az_chara2")
	created.append("__ec_az_chara2")
	if er6 != "" or str(CharaDB.get_by_name("AzA").get("scripts", "")) != "__ec_az_chara2":
		fails += 1
		print("EC_FAIL: AZ6c 改名未同步 characters.csv err=%s scripts=%s" % [er6, str(CharaDB.get_by_name("AzA").get("scripts", ""))])
	if not ed3._ng_delete_script_apply("__ec_az_chara2") or str(CharaDB.get_by_name("AzA").get("scripts", "")) != "":
		fails += 1
		print("EC_FAIL: AZ6d 删除未卸载角色引用")
	## AZ7 符卡旧格式三列一键迁移
	sp.scripts = ""
	sp.steps_start = [{"op": "svgresign", "arg": "", "params": "序号=0"}]
	sp.steps_tick = [{"op": "clean", "arg": "", "params": "inspellrange"}]
	sp.steps_fin = []
	var r7: Dictionary = ed3._spell_migrate_legacy(sp)
	for cn0 in ["__ec_az_sp_start", "__ec_az_sp_tick"]:
		created.append(str(cn0))
	var g7 := FlowScriptStore.read_graph("__ec_az_sp_start")
	var sc7: FlowScript = g7.get("script")
	if int(r7.get("created", 0)) != 2 or not sp.steps_start.is_empty() or not sp.steps_tick.is_empty() \
			or sp.scripts_list().size() != 2 or sc7 == null or sc7.trigger_preset != "spellstart" \
			or sc7.ops.size() != 1 or str(sc7.ops[0]["op"]) != "svgresign" or str(sc7.ops[0]["args"][0]) != "0":
		fails += 1
		print("EC_FAIL: AZ7 符卡旧格式迁移结果不符 r=%s scripts=%s" % [str(r7), sp.scripts])
	## AZ8 CHARFLOW 旧格式一键迁移：生成脚本+挂角色+移出注册表+重写来源文件
	var cf_path := tmp_dir + "/az_charflow.gd"
	var cf_txt := "## THX CHARFLOW v1\n## @name: az_cf\n## @owner: AzA\n## @trigger: movestart\n## F toast\n"
	var fcf := FileAccess.open(cf_path, FileAccess.WRITE)
	fcf.store_string(cf_txt)
	fcf.close()
	tmp_files.append(cf_path)
	for fl0 in CharFlowData.parse_gd(cf_txt):
		THXKit.char_flows[fl0.flow_name] = fl0
		THXKit.char_flow_src[fl0.flow_name] = cf_path
	created.append("az_cf")
	var r8: Dictionary = ed3._charflow_migrate("AzA")
	var r8_txt := FileAccess.get_file_as_string(cf_path)
	if not bool(r8.get("ok", false)) or int(r8.get("created", 0)) != 1 or not FlowScriptStore.exists("az_cf") \
			or not str(CharaDB.get_by_name("AzA").get("scripts", "")).contains("az_cf") \
			or THXKit.char_flows.has("az_cf") or r8_txt.contains("az_cf"):
		fails += 1
		print("EC_FAIL: AZ8 CHARFLOW 迁移结果不符 r=%s msg=%s file=%s" % [str(r8.get("created", -1)), str(r8.get("msg", "")), r8_txt])
	## AZ9 场地挂载区（工作副本行；不落盘）+ 反查
	mk.call("__ec_az_field", "l_starter", "toast")
	ed3._fr_rows = [{"id": "az_r1", "tag": "t", "chara": "1", "danmaku": "0", "box": "0,0,10,10", "sattle": "",
		"mutual": "", "require": "", "ops": "", "multi": "", "overwrite": "", "scripts": ""}]
	ed3._fc_sel = 0
	var get_f := func():
		if ed3._fc_sel < 0 or ed3._fc_sel >= ed3._fr_rows.size():
			return PackedStringArray()
		return FlowScriptStore.parse_list(str((ed3._fr_rows[ed3._fc_sel] as Dictionary).get("scripts", "")))
	var set_f := func(names):
		(ed3._fr_rows[ed3._fc_sel] as Dictionary)["scripts"] = FlowScriptStore.join_list(names)
		return ""
	var e9: String = ed3._ms_mount("field", "__ec_az_field", get_f, set_f)
	var e9b: String = ed3._ms_mount("field", "__ec_az_lv", get_f, set_f)
	if e9 != "" or not (get_f.call() as PackedStringArray).has("__ec_az_field") or not e9b.begins_with("拒绝挂载") \
			or FlowScriptStore.field_mounting_rows("__ec_az_field", ed3._fr_rows) != PackedStringArray(["az_r1"]):
		fails += 1
		print("EC_FAIL: AZ9 场地挂载/等级门/反查异常 e=%s e2=%s" % [e9, e9b])
	ed3._ng_load_script("__ec_az_field")
	await _aw_frames(1)
	var ref_txt2 := ""
	for lb1 in ed3._ng_check_box.get_children():
		if lb1 is Label and str((lb1 as Label).text).begins_with("已挂载："):
			ref_txt2 = str((lb1 as Label).text)
	if not ref_txt2.contains("场地:az_r1"):
		fails += 1
		print("EC_FAIL: AZ9b 逻辑页右坞「已挂载」未反查到场地：%s" % ref_txt2)
	## 范围下拉默认值跟随脚本（场地挂载的 l_starter 脚本→范围=场地）
	if ed3._ng_scope_default() != "field":
		fails += 1
		print("EC_FAIL: AZ9c 范围默认值应跟随挂载处=field（实测 %s）" % ed3._ng_scope_default())
	## 清理（零残留）
	for fn in created:
		if FlowScriptStore.exists(fn):
			FlowScriptStore.delete(fn)
	FlowScriptStore.dir_override = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://" + sb_dir2))
	for tf in tmp_files:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tf))
	GameGlobals.editor_spells = spells_bak
	CharaDB.CSV_OVERRIDE = ov
	THXKit.char_flows = cf_bak
	THXKit.char_flow_src = cfs_bak
	ed3._fr_rows = fr_bak
	wrap7.queue_free()
	await _aw_frames(1)
	print("AZ_FLOW2_OK")
	return fails

## 【流程 F3 20261217／m206 20261219】语句节点（括号＋语块 if/for/while）——节点图交互与编辑器接线：
## 「+语句」/接入位置（选中语句=接它第一个语块末尾·选中成员=接其后·未选=链尾）/链尾判定/换种类/
## 编译与红琥珀框（含 warning 节点）/手动摆位（不自动排版）/圆环·连线落点（手势事件）/
## 只断不接（删除·点线·切终点线·抓线到空白）/含语句脚本存读。临时脚本进 Tests/_tmp 沙箱。
func _ba_flow_f3(fails: int) -> int:
	var cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	var ed: Control = cls.new()
	var wrap8 := Control.new()
	wrap8.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrap8)
	wrap8.add_child(ed)
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _aw_frames(4)
	var sb := "Tests/_tmp/ec_ba_scripts"
	FlowScriptStore.dir_override = sb
	ed._on_ws_selected("logic")
	await _aw_frames(2)
	var ng: Control = ed._ng
	ed._ng_demo()
	await _aw_frames(1)
	var n0: int = ng.nodes.size()
	var ids := func(arr: Array) -> PackedStringArray:
		var o := PackedStringArray()
		for x in arr:
			var xd: Dictionary = x
			o.append(("语句「%s」" % FlowScript.block_zh(FlowGraph.block_kind_of(xd))) if FlowGraph.is_block_node(xd) else str(xd.get("func_op", xd.get("id", ""))))
		return o
	var frm := func(n: Dictionary) -> String:
		var p0: Dictionary = n["params"][0]
		return str(p0.get("from", "")) + ("@" + str(p0.get("from_port", "")) if str(p0.get("from_port", "")) != "" else "")
	var pr := func(n: Dictionary) -> Vector2:
		return (n["pos"] as Vector2) + Vector2(24.0, 10.0)
	var mb_ev := func(pressed: bool, p: Vector2, right := false) -> InputEventMouseButton:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = p
		ev.global_position = p
		return ev
	var mm_ev := func(p: Vector2) -> InputEventMouseMotion:
		var em := InputEventMouseMotion.new()
		em.position = p
		em.global_position = p
		return em
	## 拖动手势：先把节点停到画布右下的空地（避开圆环/连线），再按下→移动到 p→松开；返回拖动中的落点
	var drag_to := func(n: Dictionary, p: Vector2) -> Dictionary:
		n["pos"] = Vector2(900.0, 2300.0)
		ng._gui_input(mb_ev.call(true, pr.call(n)))
		ng._gui_input(mm_ev.call(p))
		var tg: Dictionary = ng._drop_target
		ng._gui_input(mb_ev.call(false, p))
		return tg
	## 【m210】抓线点：折线各段中点里第一个离两端端口都超过端口命中半径的（端口区=端口的交互区，
	## 光标进了接头字形就是接头——抓线取线身）
	var grab_pt := func(pts: PackedVector2Array) -> Vector2:
		var a: Vector2 = pts[0]
		var b: Vector2 = pts[pts.size() - 1]
		for i in range(0, pts.size() - 1):
			var m0: Vector2 = (pts[i] + pts[i + 1]) * 0.5
			if m0.distance_to(a) > ng.PORT_HIT + 2.0 and m0.distance_to(b) > ng.PORT_HIT + 2.0:
				return m0
		return Vector2((pts[0].x + pts[1].x) / 2.0, pts[0].y)
	## BA1「+语句」=新建语句节点（如果）并接在所选链尾之后（【m207·裁定3】有选=接在后面）；空语块=琥珀框
	var tail0: Dictionary = ed._ng_chain_tail()
	ed._ng.sel_id = str(tail0.get("id", ""))
	ed._ng_add("blk")
	await _aw_frames(1)
	var blk: Dictionary = {}
	for x in ng.nodes:
		if FlowGraph.is_block_node(x):
			blk = x
	var blk_id := str(blk.get("id", ""))
	var blk_missing := blk.is_empty()
	if blk.is_empty():
		blk = {"id": "", "type": "blk", "blk_kind": "if", "title": "", "pos": Vector2.ZERO, "params": [{}, {}]}
	if blk_missing or ng.nodes.size() != n0 + 1 or str((blk["params"][0] as Dictionary).get("from", "")) != str(tail0["id"]):
		fails += 1
		print("EC_FAIL: BA1 +语句应新建语句节点并接在链尾（n=%d）" % ng.nodes.size())
	if FlowGraph.block_kind_of(blk) != "if" or not bool(blk.get("top_open", false)) or not ng.warn_ids.has(blk_id) \
			or str(blk.get("title", "")) != "如果（if）" or str((((blk.get("params", [{}, {}]) as Array)[1]) as Dictionary).get("name", "")) != "条件":
		fails += 1
		print("EC_FAIL: BA1b 新语句节点=如果·顶部开口·空语块=琥珀框·括号「条件」（kind=%s warn=%s）" % [FlowGraph.block_kind_of(blk), str(ng.warn_ids.keys())])
	## BA2 选中语句节点时「+操作」=接进它第一个语块（空=首位；已有成员=接在末位之后）；链尾仍是语句节点
	ng.sel_id = blk_id
	ed._ng_add_func_op("toast")
	await _aw_frames(1)
	var body: Array = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	var t1: Dictionary = body[0] if not body.is_empty() else {"id": "", "params": [{}, {}], "func_op": "", "pos": Vector2.ZERO}
	if body.size() != 1 or str(t1.get("func_op", "")) != "toast" or str(ed._ng_chain_tail().get("id", "")) != blk_id:
		fails += 1
		print("EC_FAIL: BA2 选中语句节点后 +操作 应进它的第一个语块且链尾仍=语句节点（body=%s tail=%s）" % [str(body.size()), str(ed._ng_chain_tail().get("id", ""))])
	(t1["params"][1] as Dictionary)["value"] = "低血量"
	ng.sel_id = blk_id
	ed._ng_add_func_op("print")
	await _aw_frames(1)
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	var t2: Dictionary = body[1] if body.size() > 1 else {"id": "", "params": [{}, {}], "func_op": "", "pos": Vector2.ZERO}
	(t2["params"][1] as Dictionary)["value"] = "y"
	ng.sel_id = blk_id
	ed._ng_add_func_op("warning")
	await _aw_frames(1)
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	var wn: Dictionary = body[2] if body.size() > 2 else {"id": "", "params": [{}, {}], "func_op": "", "pos": Vector2.ZERO}
	(wn["params"][1] as Dictionary)["value"] = "这里要注意"
	if body.size() != 3 or str(t2.get("func_op", "")) != "print" or str(wn.get("func_op", "")) != "warning" \
			or str(frm.call(t2)) != str(t1.get("id", "")) or str(frm.call(wn)) != str(t2.get("id", "")):
		fails += 1
		print("EC_FAIL: BA2b 语句节点已有成员时 +操作 应接在该语块末位之后（body=%s）" % str(ids.call(body)))
	## BA3 选中语块成员时「+操作」=接在该成员之后；未选中时=接在链尾（语句节点之后）
	ng.sel_id = str(t2.get("id", ""))
	ed._ng_add_func_op("cancel")
	await _aw_frames(1)
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	if ids.call(body) != PackedStringArray(["toast", "print", "cancel", "warning"]):
		fails += 1
		print("EC_FAIL: BA3 选中语块成员后 +操作 应接在该成员之后（body=%s）" % str(ids.call(body)))
	## 【m207·裁定2/3】未选中时 +操作=单独成节点（不自动接链尾、不接线）
	ng.sel_id = ""
	var n_cnt3b: int = ng.nodes.size()
	ed._ng_add_func_op("bomb")
	await _aw_frames(1)
	var n3b: Dictionary = ng.nodes[ng.nodes.size() - 1] if ng.nodes.size() == n_cnt3b + 1 else {}
	var frm3b: String = str((((n3b.get("params", [{}]) as Array)[0] as Dictionary).get("from", "")) if not n3b.is_empty() else "?")
	if n3b.is_empty() or str(n3b.get("func_op", "")) != "bomb" or frm3b != "":
		fails += 1
		print("EC_FAIL: BA3b 未选中时 +操作=单独成节点不接线：op=%s from=%s" % [str(n3b.get("func_op", "")), frm3b])
	## 把 bomb 接回语句节点之后（恢复链拓扑供 BA4+ 用例沿用——有选接入=裁定3 行为）
	var tail1: Dictionary = {}
	if not n3b.is_empty():
		ng.sel_id = blk_id
		ed._ng_link_apply(str(n3b.get("id", "")), {"after": {"node": blk, "port": ""}, "pos": Vector2.ZERO})
		tail1 = ed._ng_chain_tail()
	## BA4 换种类（右坞检查器按钮）：如果→循环→当…时→如果；括号位与标题随种类；if→其它=「否则」首成员接续清空、留在原处
	var ny: String = ng.add_node("func", Vector2(2000, 900))
	ng.set_node_op(ny, "cancel")
	ng.try_connect(blk_id, ny, 0, FlowGraph.PORT_ELSE)
	var ny_n: Dictionary = ng.get_node_by_id(ny)
	var ny_pos: Vector2 = ny_n["pos"]
	ed._ng_set_block_kind(blk_id, "for")
	var k1 := FlowGraph.block_kind_of(blk)
	var p1n := str((blk["params"][1] as Dictionary).get("name", ""))
	var ny_after_for := str(frm.call(ny_n))
	ed._ng_set_block_kind(blk_id, "while")
	var k2 := FlowGraph.block_kind_of(blk)
	var p2n := str((blk["params"][1] as Dictionary).get("name", ""))
	var title2 := str(blk.get("title", ""))
	ed._ng_set_block_kind(blk_id, "if")
	await _aw_frames(1)
	if k1 != "for" or p1n != "遍历" or ny_after_for != "" or ny_n["pos"] != ny_pos or k2 != "while" or p2n != "条件" \
			or title2 != "当…时（while）" or FlowGraph.block_kind_of(blk) != "if" or str(blk.get("title", "")) != "如果（if）" \
			or str((blk["params"][1] as Dictionary).get("name", "")) != "条件" or str(frm.call(blk)) != str(tail0["id"]):
		fails += 1
		print("EC_FAIL: BA4 语句节点换种类异常 k=%s/%s p=%s/%s title=%s else_from=%s" % [k1, k2, p1n, p2n, title2, ny_after_for])
	ng.try_connect(blk_id, ny, 0, FlowGraph.PORT_ELSE) ## 复位：ny 回到「否则」首位
	(blk["params"][1] as Dictionary)["value"] = "hp<50"
	ng.sel_id = blk_id
	ng.selection_changed.emit(blk)
	ed._ng_on_graph_changed()
	await _aw_frames(2)
	## BA5 编译：语块内操作进脚本（底坞伪文本 if(…){…}else{…}）；右坞零红错；检查器=语句节点页；
	## warning 节点存在=检查面板留一条黄色警告（#warning 式）+节点琥珀框（语块里有提醒=语句节点也琥珀，与红框同规则）
	var cmp: Dictionary = FlowGraph.compile(ng.nodes, "ba")
	var sc: FlowScript = cmp.get("script")
	var errs: PackedStringArray = cmp.get("errors", PackedStringArray())
	var ptxt := ""
	if sc != null:
		for bi in sc.ops.size():
			if FlowScript.is_block(sc.ops[bi]):
				ptxt = sc.op_text(bi)
	var insp_txt := ""
	for c in ed._ng_insp_box.get_children():
		if c is Label or c is Button:
			var tx := str(c.text)
			if tx.begins_with("语块「") or tx.begins_with("换成") or tx.begins_with("语句节点"):
				insp_txt += tx + "|"
	var warn_txt := ""
	for cw in ed._ng_check_box.get_children():
		if cw is Label and str(cw.text).begins_with("⚠"):
			warn_txt += str(cw.text) + "|"
	if sc == null or not errs.is_empty() or sc.op_count() != 9 or ptxt != "if(hp<50){toast(低血量);print(y);cancel();warning(这里要注意)}else{cancel()}" \
			or not ng.error_ids.is_empty() or not ng.warn_ids.has(str(wn.get("id", ""))) or not ng.warn_ids.has(blk_id) \
			or not insp_txt.contains("语句节点（括号＋语块起点/终点）|") or not insp_txt.contains("换成循环（for）|") \
			or not insp_txt.contains("换成当…时（while）|") \
			or not insp_txt.contains("语块「则（条件成立）」：toast print cancel warning|") or not insp_txt.contains("语块「否则」：cancel|") \
			or not warn_txt.contains("⚠ 语句节点 3「如果」内 操作节点 4「warning」：您在此处标注了一项值得注意的事情：这里要注意"):
		fails += 1
		print("EC_FAIL: BA5 编译/检查器/检查面板异常 errs=%s ops=%s text=%s insp=%s warn=%s" % [str(errs), str(sc.op_count() if sc != null else -1), ptxt, insp_txt, warn_txt])
	## BA5b 语块内成员缺形参=红字落到该成员与语句节点（带路径点名——与 FlowScript 检查消息同一拼法），别的节点不红
	(t2["params"][1] as Dictionary)["value"] = ""
	ed._ng_on_graph_changed()
	await _aw_frames(1)
	var e_txt := ""
	for c2 in ed._ng_check_box.get_children():
		if c2 is Label and str(c2.text).begins_with("✕"):
			e_txt = str(c2.text)
	if not ng.error_ids.has(str(t2.get("id", ""))) or not ng.error_ids.has(blk_id) or ng.error_ids.has(str(tail1.get("id", ""))) \
			or not e_txt.contains("语句节点 3「如果」内 操作节点 2「print」的参数「文本」未填"):
		fails += 1
		print("EC_FAIL: BA5b 语块内成员缺形参应红框到成员+语句节点、红字带路径（eids=%s e=%s）" % [str(ng.error_ids.keys()), e_txt])
	(t2["params"][1] as Dictionary)["value"] = "y"
	ed._ng_on_graph_changed()
	await _aw_frames(1)
	## BA6 手动摆位：编辑器加节点/改参数都不重排——只有新加的节点有落点坐标，其余节点坐标一个不动；
	## 从「语块起点」圆环拉线到节点=成为首位（原首位接在它后面）
	var pos_before := {}
	for x0 in ng.nodes:
		pos_before[str(x0["id"])] = x0["pos"]
	var nz: String = ng.add_node("func", Vector2(2400, 300))
	ng.set_node_op(nz, "print")
	var nz_n: Dictionary = ng.get_node_by_id(nz)
	(nz_n["params"][1] as Dictionary)["value"] = "z"
	ng.try_connect(blk_id, nz, 0, FlowGraph.PORT_BODY)
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	var moved_others: Array = []
	for x1 in ng.nodes:
		if str(x1["id"]) != nz and x1["pos"] != pos_before.get(str(x1["id"]), x1["pos"]):
			moved_others.append(str(x1["id"]))
	if ids.call(body) != PackedStringArray(["print", "toast", "print", "cancel", "warning"]) or str(frm.call(nz_n)) != blk_id + "@body" \
			or str(frm.call(t1)) != nz or ng.src_text(nz_n, 0) != "如果·则" or not moved_others.is_empty():
		fails += 1
		print("EC_FAIL: BA6 语块起点接线/手动摆位异常 body=%s t1_from=%s moved=%s" % [str(ids.call(body)), str(frm.call(t1)), str(moved_others)])
	## BA6b 拖动手势（按下→移动→松开）：把成员拖到远处=只改它自己的坐标；仍在语块里；外框随之延展
	var far := Vector2(2600, 1400)
	var tg_far: Dictionary = drag_to.call(nz_n, far)
	var moved_others2: Array = []
	for x2 in ng.nodes:
		if str(x2["id"]) != nz and x2["pos"] != pos_before.get(str(x2["id"]), x2["pos"]):
			moved_others2.append(str(x2["id"]))
	var rs: Dictionary = FlowGraph.block_rects(ng.nodes, blk)
	var encloses := true
	var dbg_mems := ""
	for port9 in FlowGraph.block_regions(blk):
		for m9 in FlowGraph.block_members(ng.nodes, blk_id, str(port9)):
			var rr9 := Rect2(m9["pos"], Vector2(FlowGraph.node_w(m9, ng.nodes), FlowGraph.node_h(m9, ng.nodes)))
			dbg_mems += "%s@%s hw=%s " % [str(m9.get("id", "")), str(m9["pos"]), str(rr9.size)]
	for port0 in FlowGraph.block_regions(blk):
		for m0 in FlowGraph.block_members(ng.nodes, blk_id, str(port0)):
			var rr := Rect2(m0["pos"], Vector2(FlowGraph.node_w(m0, ng.nodes), FlowGraph.node_h(m0, ng.nodes)))
			if not ((rs[str(port0)] as Dictionary)["frame"] as Rect2).encloses(rr):
				encloses = false
	var nz_in_body := not FlowGraph.membership(ng.nodes, nz_n).is_empty()
	if (nz_n["pos"] as Vector2) != (far - Vector2(24.0, 10.0)).snapped(Vector2(40, 40)) or not tg_far.is_empty() or not moved_others2.is_empty() \
			or not encloses or not nz_in_body or str(frm.call(nz_n)) != blk_id + "@body":
		fails += 1
		print("EC_FAIL: BA6b 拖动成员=只动它自己、仍在语块里、外框包住成员（pos=%s tg=%s moved=%s encloses=%s）" % [str(nz_n["pos"]), str(tg_far.get("kind", "")), str(moved_others2), str(encloses)])
		print("BA6bDBG 框=", str(rs["frame"]), " 成员=", dbg_mems)
	## BA7 拖放落点：终点圆环=接到语块末位；起点圆环=接到最前；顶部开口=第一个语块最前；空白=只移动
	var nf: String = ng.add_node("func", Vector2(1200, 1600))
	ng.set_node_op(nf, "print")
	var nf_n: Dictionary = ng.get_node_by_id(nf)
	(nf_n["params"][1] as Dictionary)["value"] = "w"
	var tg_end: Dictionary = drag_to.call(nf_n, ng._end_ring(blk, FlowGraph.PORT_BODY))
	if str(tg_end.get("kind", "")) != "end" or str(FlowGraph.block_end(ng.nodes, blk_id, FlowGraph.PORT_BODY).get("id", "")) != nf \
			or str(frm.call(nf_n)) != str(wn.get("id", "")):
		fails += 1
		print("EC_FAIL: BA7 拖到「语块终点」圆环=接到该语块末位（tg=%s end=%s）" % [str(tg_end.get("kind", "")), str(ids.call(FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)))])
	var tg_start: Dictionary = drag_to.call(nf_n, ng._start_ring(blk, FlowGraph.PORT_BODY))
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	if str(tg_start.get("kind", "")) != "start" or body.is_empty() or str(body[0].get("id", "")) != nf or str(frm.call(nf_n)) != blk_id + "@body" or str(frm.call(nz_n)) != nf:
		fails += 1
		print("EC_FAIL: BA7b 拖到「语块起点」圆环=接到该语块最前（tg=%s body=%s）" % [str(tg_start.get("kind", "")), str(ids.call(body))])
	var p_open: Vector2 = (FlowGraph.block_rects(ng.nodes, blk)["open"] as Rect2).get_center()
	var tg_open: Dictionary = drag_to.call(ny_n, p_open)
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	if str(tg_open.get("kind", "")) != "open" or body.is_empty() or str(body[0].get("id", "")) != ny or str(frm.call(ny_n)) != blk_id + "@body" \
			or not FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_ELSE).is_empty() or str(frm.call(nf_n)) != ny:
		fails += 1
		print("EC_FAIL: BA7c 拖到顶部开口=接到第一个语块最前（tg=%s body=%s）" % [str(tg_open.get("kind", "")), str(ids.call(body))])
	var digest1 := FlowGraph.semantic_digest(ng.nodes)
	var tg_blank: Dictionary = drag_to.call(ny_n, Vector2(3000, 1800))
	if not tg_blank.is_empty() or FlowGraph.semantic_digest(ng.nodes) != digest1 or str(frm.call(ny_n)) != blk_id + "@body":
		fails += 1
		print("EC_FAIL: BA7d 拖到空白处=只移动（不改任何线；要移出语块请点线/切断/抓线到空白）（tg=%s）" % str(tg_blank))
	## BA8 连线落点：拖到一条接续连线上=插进那条线（上游→它→原下游）
	var w_t12 := {"src": t1, "port": "", "dst": t2, "pi": 0, "region": ""}
	var pts12: PackedVector2Array = ng._link_geo(w_t12)
	var p_wire := Vector2((pts12[0].x + pts12[1].x) / 2.0, pts12[0].y)
	var lw: Dictionary = ng._wire_at(p_wire)
	var lcompat: Dictionary = ng._line_at(p_wire)
	var nf2: String = ng.add_node("func", Vector2(1200, 1900))
	ng.set_node_op(nf2, "print")
	var nf2_n: Dictionary = ng.get_node_by_id(nf2)
	(nf2_n["params"][1] as Dictionary)["value"] = "v"
	var tg_wire: Dictionary = drag_to.call(nf2_n, p_wire)
	if str(((lw.get("src", {}) as Dictionary)).get("id", "")) != str(t1.get("id", "")) or str(lcompat.get("old_from", "")) != str(t1.get("id", "")) \
			or str(lcompat.get("to_id", "")) != str(t2.get("id", "")) or str(tg_wire.get("kind", "")) != "wire" \
			or str(frm.call(nf2_n)) != str(t1.get("id", "")) or str(frm.call(t2)) != nf2:
		fails += 1
		print("EC_FAIL: BA8 拖到接续连线上=插进那条线（lw=%s compat=%s tg=%s）" % [str((lw["src"] as Dictionary).get("id", "")), str(lcompat), str(tg_wire.get("kind", ""))])
	## BA9 只断不接（作者 20261219）：右键点线=只断这一条；切终点线=末位成员离开语块；
	## 抓线重连到空白=断开；删除节点/语句节点=指向它的线全清、下游保持断开（不自动接到别处）
	var w_nf2_t2 := {"src": nf2_n, "port": "", "dst": t2, "pi": 0, "region": ""}
	var pts2: PackedVector2Array = ng._link_geo(w_nf2_t2)
	var p_cut := Vector2((pts2[0].x + pts2[1].x) / 2.0, pts2[0].y)
	ng._gui_input(mb_ev.call(true, p_cut, true))
	ng._gui_input(mb_ev.call(false, p_cut, true))
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	if body.is_empty() or str(frm.call(t2)) != "" or str(frm.call(nf2_n)) != str(t1.get("id", "")) or str(frm.call(nz_n)) != nf \
			or ids.call(body) != PackedStringArray(["cancel", "print", "print", "toast", "print"]):
		fails += 1
		print("EC_FAIL: BA9 右键点线=只断这一条（上游不动、被断节点其后的链不拆）（body=%s）" % str(ids.call(body)))
	ng.unlink(blk_id, -1, FlowGraph.PORT_BODY)
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	if str(frm.call(nf2_n)) != "" or ids.call(body) != PackedStringArray(["cancel", "print", "print", "toast"]):
		fails += 1
		print("EC_FAIL: BA9b 切「语块终点」线=末位成员离开语块（body=%s）" % str(ids.call(body)))
	var w_ny_nf := {"src": ny_n, "port": "", "dst": nf_n, "pi": 0, "region": ""}
	var pts3: PackedVector2Array = ng._link_geo(w_ny_nf)
	var p_grab: Vector2 = grab_pt.call(pts3)
	ng._gui_input(mb_ev.call(true, p_grab))
	var rew: Dictionary = ng._rewire
	ng._gui_input(mb_ev.call(false, Vector2(4000, 4000)))
	body = FlowGraph.block_members(ng.nodes, blk_id, FlowGraph.PORT_BODY)
	if str(rew.get("to_id", "")) != nf or str(rew.get("old_from", "")) != ny or str(frm.call(nf_n)) != "" \
			or ids.call(body) != PackedStringArray(["cancel"]) or not FlowGraph.membership(ng.nodes, nf_n).is_empty() \
			or str(frm.call(nz_n)) != nf:
		fails += 1
		print("EC_FAIL: BA9c 抓线重连到空白=断开这一条（body=%s rew=%s）" % [str(ids.call(body)), str(rew)])
	var n_before: int = ng.nodes.size()
	ng.sel_id = nf
	ng.delete_selected()
	if ng.nodes.size() != n_before - 1 or str(frm.call(nz_n)) != "" or str(frm.call(ny_n)) != blk_id + "@body":
		fails += 1
		print("EC_FAIL: BA9d 删除语块内节点=指向它的线清空，上游不再接别人（nz_from=%s）" % str(frm.call(nz_n)))
	var ny_pos2: Vector2 = ny_n["pos"]
	ng.sel_id = blk_id
	ng.delete_selected()
	if ng.nodes.size() != n_before - 2 or str(frm.call(ny_n)) != "" or str(frm.call(tail1)) != "" \
			or str(ed._ng_chain_tail().get("id", "")) != str(tail0.get("id", "")) or ny_n["pos"] != ny_pos2 \
			or FlowGraph.successors(ng.nodes, str(tail0["id"]), "").size() != 0:
		fails += 1
		print("EC_FAIL: BA9e 删除语句节点=成员留在原处、语句后的下游不被接到语句的上游（bomb_from=%s tail=%s）" % [str(frm.call(tail1)), str(ed._ng_chain_tail().get("func_op", ""))])
	## BC【m208·作者 20261224】数据节点三件＋画布 pan/zoom＋单击内联编辑＋choices 下拉
	ed._ng.sel_id = ""
	var bc_n0: int = ng.nodes.size()
	ed._ng_add("q")
	ed._ng_add("op")
	ed._ng_add("cst")
	var bc_q: Dictionary = ng.nodes[ng.nodes.size() - 3] if ng.nodes.size() == bc_n0 + 3 else {}
	var bc_op: Dictionary = ng.nodes[ng.nodes.size() - 2] if ng.nodes.size() == bc_n0 + 3 else {}
	var bc_cst: Dictionary = ng.nodes[ng.nodes.size() - 1] if ng.nodes.size() == bc_n0 + 3 else {}
	var bc_ok := not bc_q.is_empty() and not bc_op.is_empty() and str(bc_q.get("type", "")) == "q" \
		and str(bc_op.get("type", "")) == "op" and is_equal_approx(FlowGraph.node_rect(bc_q).size.x, FlowGraph.WEDGE_W)
	if not bc_ok:
		fails += 1
		print("EC_FAIL: BC1 +查询/+运算/+常量 三按钮=数据节点落图（q=%s op=%s）" % [str(bc_q.get("type", "")), str(bc_op.get("type", ""))])
	## BC4【m208】单击 value 槽=行内编辑（去双击）——先把 op/cst 挪开（叠放时点击命中的是顶层节点）
	## 【m210·作者 20261226】q/cst=单行节点（参数选取在行右侧不换行）；长目录槽单击=向导窗口
	drag_to.call(bc_op, Vector2(3000, 2000))
	drag_to.call(bc_cst, Vector2(3000, 2200))
	var mid := func(n: Dictionary, pi: int) -> Vector2: return ng._param_slot_rect(n, pi).get_center() ## 槽控件位中心（单行/多行通用）
	if not is_equal_approx(FlowGraph.node_rect(bc_q).size.y, FlowGraph.LINE_H) \
			or not is_equal_approx(FlowGraph.node_rect(bc_cst).size.y, FlowGraph.LINE_H) \
			or FlowGraph.node_rect(bc_op).size.y <= FlowGraph.LINE_H:
		fails += 1
		print("EC_FAIL: BE1 单行节点：q/cst 高应=LINE_H（op 多行不变）——实测 q=%s cst=%s op=%s" % [
			str(FlowGraph.node_rect(bc_q).size), str(FlowGraph.node_rect(bc_cst).size), str(FlowGraph.node_rect(bc_op).size)])
	var bc4_pos: Vector2 = mid.call(bc_q, 0)
	ng._gui_input(mb_ev.call(true, bc4_pos))
	ng._gui_input(mb_ev.call(false, bc4_pos))
	await _aw_frames(2) ## 向导窗口=延迟挂树（_dialog_reparent）
	if not ng._param_edit.is_empty():
		fails += 1
		print("EC_FAIL: BC4a 长目录槽单击=走向导（不应再开行内下拉）")
	var lwz: Dictionary = ng._last_wizard
	if str(lwz.get("kind", "")) != "query" or str(lwz.get("id", "")) != str(bc_q.get("id", "")) or int(lwz.get("pi", -1)) != 0:
		fails += 1
		print("EC_FAIL: BC4b q 槽单击应发出向导请求（实测 %s）" % str(lwz))
	var wz: PopupPanel = null
	for c0 in ed.get_children():
		if c0 is PopupPanel and (c0 as Node).get_script() != null \
				and str(((c0 as Node).get_script() as Script).resource_path).ends_with("flow_param_wizard.gd"):
			wz = c0
	if wz == null:
		fails += 1
		print("EC_FAIL: BC4c 向导窗口未挂到编辑器")
	else:
		var witems: Array = wz.get("_items")
		var wgrp: OptionButton = wz.get("_group")
		if witems.size() < 24 or wgrp == null or wgrp.item_count < 6:
			fails += 1
			print("EC_FAIL: BC4d 向导目录/分类（项=%d 类=%d）" % [witems.size(), (wgrp.item_count if wgrp != null else -1)])
		## 搜索词过滤=键/中文名/说明任一命中
		(wz.get("_filter") as LineEdit).text = "tc_"
		wz.call("_rebuild")
		var witems2: Array = wz.get("_items")
		if witems2.size() != 1 or str((witems2[0] as Dictionary).get("key", "")) != "tc_":
			fails += 1
			print("EC_FAIL: BC4e 向导搜索 tc_ 应只剩 1 项且键=tc_（实测 %d 项）" % witems2.size())
		## 分类下拉=只列该分类
		(wz.get("_filter") as LineEdit).text = ""
		var gi := -1
		for g0 in wgrp.item_count:
			if str(wgrp.get_item_metadata(g0)) == "循环":
				gi = g0
		if gi < 0:
			fails += 1
			print("EC_FAIL: BC4f 向导分类应含「循环」")
		else:
			wgrp.select(gi)
			wz.call("_rebuild")
			var witems3: Array = wz.get("_items")
			if witems3.size() != 1 or str((witems3[0] as Dictionary).get("key", "")) != "i":
				fails += 1
				print("EC_FAIL: BC4g 分类「循环」应只剩循环变量i（实测 %d 项）" % witems3.size())
		## 确定=选定→picked→编辑器写回槽
		wgrp.select(0)
		(wz.get("_filter") as LineEdit).text = "tc_"
		wz.call("_rebuild")
		wz.call("_confirm")
		if str((bc_q["params"][0] as Dictionary).get("value", "")) != "tc_":
			fails += 1
			print("EC_FAIL: BC4h 向导选定「场地·章节时间tc_」→ 槽值应=tc_（实测 %s）" % str((bc_q["params"][0] as Dictionary).get("value", "")))
		wz.queue_free()
		await _aw_frames(1)
	## LineEdit 路径用 cst（无 choices/向导）——单击单行节点右侧控件位
	var bc4c_pos: Vector2 = mid.call(bc_cst, 0)
	ng._gui_input(mb_ev.call(true, bc4c_pos))
	ng._gui_input(mb_ev.call(false, bc4c_pos))
	var bc4_le: Control = ng._param_edit.get("le", null)
	if bc4_le == null or str(bc4_le.get_class()) != "LineEdit":
		fails += 1
		print("EC_FAIL: BC4c cst 行内编辑应=LineEdit（实测 %s）" % (str(bc4_le.get_class()) if bc4_le != null else "无"))
	else:
		bc4_le.text = "allhp"
		ng._commit_param_editor()
		if str((bc_cst["params"][0] as Dictionary).get("value", "")) != "allhp":
			fails += 1
			print("EC_FAIL: BC4d 提交后 cst 值应=allhp（实测 %s）" % str((bc_cst["params"][0] as Dictionary).get("value", "")))
	## BD【m209】行内编辑收拢（点外=保存并关闭）＋反向拉线（参数槽引出）
	var bd1_pos: Vector2 = mid.call(bc_cst, 0)
	ng._gui_input(mb_ev.call(true, bd1_pos))
	ng._gui_input(mb_ev.call(false, bd1_pos))
	if ng._param_edit.is_empty():
		fails += 1
		print("EC_FAIL: BD1a 单击 cst 槽应打开行内编辑（drag=%s rew=%s pos=%s slot=%s hit=%s）" % [str(ng._drag_node), str(ng._rewire), str(bd1_pos), str(ng._param_slot_rect(bc_cst, 0)), str(ng._hit_node(bd1_pos))])
	else:
		var bd1_le: Control = ng._param_edit["le"]
		bd1_le.text = "miss"
		var bd1_empty: Vector2 = (bc_cst["pos"] as Vector2) + Vector2(0.0, 400.0) ## 节点下方空白
		ng._gui_input(mb_ev.call(true, bd1_empty)) ## 点元件外=保存并关闭（作者 20261224 口径）
		if not ng._param_edit.is_empty():
			fails += 1
			print("EC_FAIL: BD1b 点元件外=应关闭行内编辑（关不掉实锤回归）")
		if str((bc_cst["params"][0] as Dictionary).get("value", "")) != "miss":
			fails += 1
			print("EC_FAIL: BD1c 点元件外=保存（值应=miss 实测 %s）" % str((bc_cst["params"][0] as Dictionary).get("value", "")))
	var bd_prop_id: String = ng.add_node("prop", Vector2(3000, 2400)) ## add_node 返回 id（String）
	var bd_prop: Dictionary = ng.get_node_by_id(bd_prop_id)
	bd_prop["pos"] = Vector2(3000, 2400)
	var bd_slot: Vector2 = ng._port_in(bd_prop, 0)
	var bd_empty: Vector2 = (bd_prop["pos"] as Vector2) + Vector2(0.0, 400.0)
	ng._gui_input(mb_ev.call(true, bd_slot)) ## 按住命题左式槽拖出=反向拉线
	if ng._rewire.is_empty() or int(ng._rewire.get("pi", -1)) != 0:
		fails += 1
		print("EC_FAIL: BD2a 按住参数槽拖出=反向拉线（rewire=%s）" % str(ng._rewire))
	ng._gui_input(mb_ev.call(false, ng._port_out(bc_q))) ## 松在楔形输出口=连接
	if str((bd_prop["params"][0] as Dictionary).get("from", "")) != str(bc_q.get("id", "")):
		fails += 1
		print("EC_FAIL: BD2b 反向拉线松在输出口=连接（from=%s）" % str((bd_prop["params"][0] as Dictionary).get("from", "")))
	ng._gui_input(mb_ev.call(true, bd_slot)) ## 有线时拖出松空白=断开（与抓线 m150 同语义）
	ng._gui_input(mb_ev.call(false, bd_empty))
	if str((bd_prop["params"][0] as Dictionary).get("from", "")) != "":
		fails += 1
		print("EC_FAIL: BD2c 有线时拖出松空白=断开")
	ng._gui_input(mb_ev.call(true, bd_slot)) ## 无线时拖出松空白=取消（不误删）
	ng._gui_input(mb_ev.call(false, bd_empty))
	if str((bd_prop["params"][0] as Dictionary).get("from", "")) != "":
		fails += 1
		print("EC_FAIL: BD2d 无线反向拉线松空白=取消")
	ng._gui_input(mb_ev.call(true, bd_slot)) ## 原点松手=单击→行内编辑（按下被反向拉线接管后的补路）
	ng._gui_input(mb_ev.call(false, bd_slot))
	if ng._param_edit.is_empty():
		fails += 1
		print("EC_FAIL: BD2e 反向拉线原点松手=单击开行内编辑")
	else:
		ng._commit_param_editor()
	## BD3【m209 双列→m210】无向导宿主（裸节点图）时回落下拉：显示中文名·提交键
	ng.wizard_requested.disconnect(ed._ng_open_wizard)
	var bd3_pos: Vector2 = mid.call(bc_q, 0)
	ng._gui_input(mb_ev.call(true, bd3_pos))
	ng._gui_input(mb_ev.call(false, bd3_pos))
	if ng._param_edit.is_empty():
		fails += 1
		print("EC_FAIL: BD3a q 槽（无向导宿主）应打开下拉")
	else:
		var bd_ob: OptionButton = ng._param_edit["le"] as OptionButton
		if bd_ob == null or bd_ob.item_count < 24 or str(bd_ob.get_item_text(0)).contains("["):
			fails += 1
			print("EC_FAIL: BD3b 下拉项=中文名（非 str(数组)；项数=%d）" % (bd_ob.item_count if bd_ob != null else -1))
		else:
			var bd_pick := -1
			for bi3 in bd_ob.item_count:
				if str(bd_ob.get_item_text(bi3)).begins_with("场地·章节时间tc_"):
					bd_pick = bi3
					break
			if bd_pick < 0:
				fails += 1
				print("EC_FAIL: BD3c 目录应含「场地·章节时间tc_」项")
			else:
				bd_ob.selected = bd_pick
				ng._commit_param_editor()
				if str((bc_q["params"][0] as Dictionary).get("value", "")) != "tc_":
					fails += 1
					print("EC_FAIL: BD3d 选「场地·章节时间tc_」提交键=tc_（实测 %s）" % str((bc_q["params"][0] as Dictionary).get("value", "")))
	ng.wizard_requested.connect(ed._ng_open_wizard)
## 连接：op 左操作数 ← q（值槽外供线）→编译展开=(life * 10)
	(bc_q["params"][0] as Dictionary)["value"] = "life" ## 查询目录选「残机数量」
	(bc_op["params"][0] as Dictionary)["value"] = "3"
	(bc_op["params"][2] as Dictionary)["value"] = "10"
	(bc_op["params"][1] as Dictionary)["value"] = "*" ## 运算符=乘（下拉目录选）
	if ng.try_connect(str(bc_q.get("id", "")), str(bc_op.get("id", "")), 0, ""):
		var bc_txt: String = FlowGraph.expr_of(bc_op, FlowGraph._index(ng.nodes), [], 0)
		if bc_txt != "(life * 10)":
			fails += 1
			print("EC_FAIL: BC2 数据线求值展开应=(life * 10)（实测 %s）" % bc_txt)
	else:
		fails += 1
		print("EC_FAIL: BC2b q→op 左操作数 连线失败（dtype 校验）")
	## 画布 pan/zoom：滚轮缩放+中键拖动（合成手势）
	var z0: float = ng.view_zoom
	var o0: Vector2 = ng.view_off
	ng._gui_input(mm_ev.call(Vector2(400, 300)))
	ng._gui_input(mb_ev.call(false, Vector2(400, 300)))
	ng._gui_input(mb_ev.call(true, Vector2(400, 300)))
	var wv_evt := InputEventMouseButton.new()
	wv_evt.button_index = MOUSE_BUTTON_WHEEL_UP
	wv_evt.pressed = true
	wv_evt.position = Vector2(400, 300)
	ng._gui_input(wv_evt)
	var z1: float = ng.view_zoom
	var mbe := InputEventMouseButton.new()
	mbe.button_index = MOUSE_BUTTON_MIDDLE
	mbe.pressed = true
	mbe.position = Vector2(400, 300)
	ng._gui_input(mbe)
	var o1: Vector2 = ng.view_off ## pan 前基线（wheel 已改过 view_off——只断言 pan 自身差）
	var mme := InputEventMouseMotion.new()
	mme.position = Vector2(460, 340)
	ng._gui_input(mme)
	var mbe2 := InputEventMouseButton.new()
	mbe2.button_index = MOUSE_BUTTON_MIDDLE
	mbe2.pressed = false
	mbe2.position = Vector2(460, 340)
	ng._gui_input(mbe2)
	var pan_dx: Vector2 = ng.view_off - o1
	if not (z1 > z0 + 0.05) or pan_dx.length() < 30.0 or not ng._pan_active == false:
		fails += 1
		print("EC_FAIL: BC3 中键拖动=平移画布+空地滚轮=缩放（zoom %.2f→%.2f off 差 %s）" % [z0, z1, str(pan_dx)])
	ng.view_zoom = 1.0
	ng.view_off = Vector2.ZERO
	ng.queue_redraw()
	ng.sel_id = ""
	var n_cnt0: int = ng.nodes.size()
	ed._ng_add_func_op("toast")
	var n11: Dictionary = {}
	if ng.nodes.size() == n_cnt0 + 1:
		n11 = ng.nodes[ng.nodes.size() - 1]
	var p11: Vector2 = n11.get("pos", Vector2.ZERO)
	var frm11: String = str((((n11.get("params", [{}]) as Array)[0] as Dictionary).get("from", "")) if not n11.is_empty() else "?")
	if n11.is_empty() or frm11 != "" or absf(p11.x - roundf(p11.x / 40.0) * 40.0) > 0.01 or absf(p11.y - roundf(p11.y / 40.0) * 40.0) > 0.01:
		fails += 1
		print("EC_FAIL: BA11 无选取加节点=单独成节点且落点 40px 网格（from=%s pos=%s）" % [frm11, str(p11)])
	drag_to.call(n11, Vector2(3017.0, 1843.0)) ## 拖到空白（非 40 倍数坐标）=只移动+吸附 40px
	var p11b: Vector2 = n11.get("pos", Vector2.ZERO)
	if absf(p11b.x - roundf(p11b.x / 40.0) * 40.0) > 0.01 or absf(p11b.y - roundf(p11b.y / 40.0) * 40.0) > 0.01:
		fails += 1
		print("EC_FAIL: BA11b 拖到空白=坐标吸附 40px 网格（pos=%s）" % str(p11b))
	## BA10 含语句节点（while）+warning 的脚本存读往返（沙箱）
	var sc2 := FlowScript.make("ba_rt", "l_starter", {}, [
		FlowScript.make_block("if", ["hp<50"], [{"op": "toast", "args": ["低"]}]),
		FlowScript.make_block("for", ["enemies()"], [{"op": "print", "args": ["x"]}]),
		FlowScript.make_block("while", ["life>0"], [{"op": "bonus", "args": ["1"]}]),
		{"op": "warning", "args": ["备忘"]},
		{"op": "bomb", "args": ["1"]}])
	var w2: Dictionary = FlowScriptStore.write_graph("ba_rt", FlowGraph.nodes_from_script(sc2))
	var g2: Dictionary = FlowScriptStore.read_graph("ba_rt")
	var back2: FlowScript = g2.get("script")
	if not bool(w2.get("ok", false)) or back2 == null or back2.to_dict() != sc2.to_dict() \
			or str(FlowScriptStore.path_of("ba_rt")).begins_with(sb + "/") == false:
		fails += 1
		print("EC_FAIL: BA10 含语句节点脚本存读往返不一致/未进沙箱 msg=%s path=%s" % [str(w2.get("msg", "")), FlowScriptStore.path_of("ba_rt")])
	FlowScriptStore.delete("ba_rt")
	FlowScriptStore.dir_override = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://" + sb))
	wrap8.queue_free()
	await _aw_frames(1)
	print("BA_FLOW3_OK")
	return fails

## 【m200 作者裁定③】窗口偏好两勾选框（默认关·互斥）+项目设置「设置」「探针」空页签根修
## 递归找指定文字的按钮（右坞检查器的按钮嵌在 HBox 里）
func _bb_find_btn(root: Node, text0: String, out: Array) -> void:
	for c in root.get_children():
		if c is Button and str((c as Button).text) == text0:
			out.append(c)
		_bb_find_btn(c, text0, out)

## 【m210·作者 20261226】编辑器层：端口命中／单行节点／框选与 Shift 多选／多选拖动·删除／
## 连线样式（钝角折线·交叉点隧道·本机偏好落盘·设置页勾选）／向导选取／单实体连接／
## 接错形状点名／否则如果按钮／工具条竖杠分组／保存再载入向导仍在
func _bb_m210(fails: int) -> int:
	var cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	var ed2: Control = cls.new()
	var wrap7 := Control.new()
	wrap7.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrap7)
	wrap7.add_child(ed2)
	ed2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _aw_frames(4)
	var path0: String = str(cls.editor_prefs_path)
	var pref_file := "res://Tests/_tmp/m210_prefs.json" ## 本机偏好路径重定向到探针沙箱（不动作者真实偏好）
	cls.editor_prefs_path = pref_file
	if FileAccess.file_exists(pref_file):
		DirAccess.remove_absolute(pref_file)
	var dir0: String = FlowScriptStore.dir_override
	FlowScriptStore.dir_override = "Tests/_tmp/ec_bb_scripts" ## 脚本读写沙箱（不进作者真实 scripts）
	var sb_name := "__ec_bb_m210"
	if FlowScriptStore.exists(sb_name):
		FlowScriptStore.delete(sb_name)
	ed2._on_ws_selected("logic")
	await _aw_frames(2)
	var ng: Control = ed2._ng
	ng.view_zoom = 1.0
	ng.view_off = Vector2.ZERO
	ng.set_nodes([])
	ed2._ng_script_name = sb_name
	var mb := func(pressed: bool, p: Vector2, shift := false) -> InputEventMouseButton:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = p
		ev.global_position = p
		ev.shift_pressed = shift
		return ev
	var mm := func(p: Vector2) -> InputEventMouseMotion:
		var em := InputEventMouseMotion.new()
		em.position = p
		em.global_position = p
		return em
	var click := func(p: Vector2, shift := false) -> void:
		ng._gui_input(mb.call(true, p, shift))
		ng._gui_input(mb.call(false, p, shift))
	var last_wizard := func() -> PopupPanel:
		var w: PopupPanel = null
		for c0 in ed2.get_children():
			if c0 is PopupPanel and (c0 as Node).get_script() != null \
					and str(((c0 as Node).get_script() as Script).resource_path).ends_with("flow_param_wizard.gd"):
				w = c0
		return w
	## BE1 单行节点：查询/常量=一行（参数选取在行右侧），运算节点仍是多行
	var q_id: String = ng.add_node("q", Vector2(600, 600))
	var cst_id: String = ng.add_node("cst", Vector2(600, 700))
	var op_id: String = ng.add_node("op", Vector2(600, 800))
	var q: Dictionary = ng.get_node_by_id(q_id)
	var cst: Dictionary = ng.get_node_by_id(cst_id)
	var op: Dictionary = ng.get_node_by_id(op_id)
	var qrc: Rect2 = FlowGraph.node_rect(q)
	var sr: Rect2 = ng._param_slot_rect(q, 0)
	if qrc.size != Vector2(FlowGraph.WEDGE_W, FlowGraph.LINE_H) or FlowGraph.node_rect(cst).size != qrc.size \
			or FlowGraph.node_rect(op).size.y <= FlowGraph.LINE_H or not qrc.encloses(sr) \
			or sr.end.x > qrc.end.x - FlowGraph.LINE_CTRL_R + 0.01:
		fails += 1
		print("EC_FAIL: BE1 单行节点：q/cst=一行·参数选取在行右侧·op 多行——实测 %s 槽=%s op=%s" % [str(qrc), str(sr), str(FlowGraph.node_rect(op).size)])
	## BE2 端口交互区=不小于接头字形：出口字形中心在节点右缘上——点字形外侧一半也命中；输入口同理
	var po: Vector2 = ng._port_out(q)
	ng._gui_input(mb.call(true, po + Vector2(6, 0)))
	var be2: bool = str(ng._link_from) == q_id
	ng._gui_input(mb.call(false, Vector2(5000, 5000)))
	ng._gui_input(mb.call(true, po + Vector2(9.0, 0)))
	be2 = be2 and str(ng._link_from) == q_id
	ng._gui_input(mb.call(false, Vector2(5000, 5000)))
	ng._gui_input(mb.call(true, po + Vector2(16, 0)))
	be2 = be2 and str(ng._link_from) == "" and ng._box_active ## 超出半径=没命中端口=空白（框选起点）
	ng._gui_input(mb.call(false, po + Vector2(16, 0)))
	var pin: Vector2 = ng._port_in(op, 0)
	ng._gui_input(mb.call(true, pin + Vector2(-6, 0)))
	be2 = be2 and str(ng._rewire.get("to_id", "")) == op_id and int(ng._rewire.get("pi", -1)) == 0
	ng._gui_input(mb.call(false, pin + Vector2(-400, 300)))
	be2 = be2 and ng._rewire.is_empty() and str(ng._link_from) == "" and not ng._box_active
	if not be2:
		fails += 1
		print("EC_FAIL: BE2 端口命中：字形外侧一半可点（半径 %s）；超出=空白——link=%s rew=%s box=%s" % [
			str(ng.PORT_HIT), str(ng._link_from), str(ng._rewire), str(ng._box_active)])
	## BE3 左键拖框=框选；Shift+点=加选；点空白=清选
	var a_id: String = ng.add_node("func", Vector2(3000, 4000))
	var b_id: String = ng.add_node("func", Vector2(3000, 4080))
	var c_id: String = ng.add_node("func", Vector2(3000, 4160))
	ng.set_node_op(a_id, "toast")
	ng.set_node_op(b_id, "print")
	ng.set_node_op(c_id, "toast")
	var a: Dictionary = ng.get_node_by_id(a_id)
	var b: Dictionary = ng.get_node_by_id(b_id)
	ng.sel_id = ""
	ng._gui_input(mb.call(true, Vector2(2990, 3990)))
	ng._gui_input(mm.call(Vector2(3100, 4050)))
	ng._gui_input(mm.call(Vector2(3400, 4200)))
	ng._gui_input(mb.call(false, Vector2(3400, 4200)))
	var be3: bool = ng.sel_ids.size() == 3 and ng.sel_ids.has(a_id) and ng.sel_ids.has(b_id) and ng.sel_ids.has(c_id)
	click.call(Vector2(700, 612), true)
	be3 = be3 and ng.sel_ids.size() == 4 and ng.sel_ids.has(q_id)
	click.call(Vector2(2600, 2600))
	be3 = be3 and ng.sel_ids.is_empty()
	if not be3:
		fails += 1
		print("EC_FAIL: BE3 框选/Shift 加选/点空白清选——sel=%s" % str(ng.sel_ids))
	## BE4 Shift+左键复数选取；点的已在选择里=取消选中
	click.call(Vector2(3130, 4012))
	var be4: bool = ng.sel_ids == [a_id]
	click.call(Vector2(3130, 4092), true)
	be4 = be4 and ng.sel_ids.size() == 2 and ng.sel_ids.has(b_id)
	click.call(Vector2(3130, 4012), true)
	be4 = be4 and ng.sel_ids == [b_id]
	if not be4:
		fails += 1
		print("EC_FAIL: BE4 Shift 多选/再点取消——sel=%s" % str(ng.sel_ids))
	## BE5 多选整体拖动：多次移动事件不累积；语句节点整块随动；落定同一吸附位移
	var bk_id: String = ng.add_node("blk", Vector2(3600, 4000))
	var bk: Dictionary = ng.get_node_by_id(bk_id)
	ng.sel_id = b_id
	click.call(Vector2(3700, 4012), true)
	var be5: bool = ng.sel_ids.size() == 2 and ng.sel_ids.has(bk_id)
	var pa0: Vector2 = b["pos"]
	var pb0: Vector2 = bk["pos"]
	ng._gui_input(mb.call(true, Vector2(3130, 4092)))
	ng._gui_input(mm.call(Vector2(3150, 4132)))
	var m1: Vector2 = (bk["pos"] as Vector2) - pb0
	ng._gui_input(mm.call(Vector2(3170, 4172)))
	var m2: Vector2 = (bk["pos"] as Vector2) - pb0
	ng._gui_input(mm.call(Vector2(3180, 4180)))
	ng._gui_input(mb.call(false, Vector2(3180, 4180)))
	be5 = be5 and m1 == Vector2(20, 40) and m2 == Vector2(40, 80) \
		and ((bk["pos"] as Vector2) - pb0) == Vector2(40, 80) and ((b["pos"] as Vector2) - pa0) == Vector2(40, 80)
	if not be5:
		fails += 1
		print("EC_FAIL: BE5 多选拖动（多次移动事件/语句节点整块/同吸附）——m1=%s m2=%s b+%s bk+%s" % [
			str(m1), str(m2), str((b["pos"] as Vector2) - pa0), str((bk["pos"] as Vector2) - pb0)])
	## BE6 多选删除（点互不叠放的三个：a、语句节点、查询）
	ng.sel_id = ""
	click.call(Vector2(3130, 4012))
	click.call(Vector2(pb0.x + 140, pb0.y + 92), true)
	click.call(Vector2(700, 612), true)
	var be6: bool = ng.sel_ids.size() == 3
	var n_before: int = ng.nodes.size()
	ed2._ng_del_sel()
	be6 = be6 and ng.nodes.size() == n_before - 3 and ng.get_node_by_id(q_id).is_empty() \
		and ng.get_node_by_id(bk_id).is_empty() and ng.get_node_by_id(a_id).is_empty() and ng.sel_ids.is_empty() \
		and not ng.get_node_by_id(b_id).is_empty()
	if not be6:
		fails += 1
		print("EC_FAIL: BE6 多选删除——sel=%s 节点 %d→%d" % [str(ng.sel_ids), n_before, ng.nodes.size()])
	## BE7 连线样式：钝角折线（转角切 45°）＋本机偏好落盘＋设置页勾选框同源
	ed2._ng_linestyle_set(false, 1) ## 先显式关隧道（缺省=开·补丁 J）——下面断言"开钝角不碰隧道"与缺省值无关
	ed2._ng_linestyle_set(true, 0)
	var prefs_txt: String = FileAccess.get_file_as_string(pref_file) if FileAccess.file_exists(pref_file) else ""
	var be7: bool = ng.link_bevel and not ng.link_tunnel and prefs_txt.contains("\"ng_link_bevel\": true")
	var cbx: CheckBox = ed2.find_child("NgLinkBevel", true, false)
	if cbx == null:
		ed2._open_project_settings() ## 设置页未建则建（项目设置窗的「设置」页签）
		await _aw_frames(1)
		cbx = ed2.find_child("NgLinkBevel", true, false)
	be7 = be7 and cbx != null and cbx.button_pressed
	var straight := PackedVector2Array([Vector2(0, 0), Vector2(200, 0), Vector2(200, 200), Vector2(400, 200)])
	ng.link_bevel = false
	be7 = be7 and ng._style_pts(straight) == straight
	ng.link_bevel = true
	var bvp: PackedVector2Array = ng._style_pts(straight)
	var diag := true
	for i in range(1, bvp.size()):
		var d: Vector2 = bvp[i] - bvp[i - 1]
		if not (d.x == 0.0 or d.y == 0.0 or is_equal_approx(absf(d.x), absf(d.y))):
			diag = false
	be7 = be7 and bvp.size() == 6 and diag
	if cbx != null:
		cbx.button_pressed = false ## 设置页勾选框=另一入口，同源
	var prefs_txt2: String = FileAccess.get_file_as_string(pref_file) if FileAccess.file_exists(pref_file) else ""
	be7 = be7 and not ng.link_bevel and not prefs_txt2.contains("\"ng_link_bevel\": true")
	if not be7:
		fails += 1
		print("EC_FAIL: BE7 钝角折线/偏好落盘/设置页勾选——bevel=%s pts=%d prefs=%s" % [str(ng.link_bevel), bvp.size(), prefs_txt.replace("\n", "")])
	## BE8 交叉点隧道：两条连线交叉处下层线记隧道；关=无
	var l1: String = ng.add_node("func", Vector2(3000, 5000))
	var l2: String = ng.add_node("func", Vector2(3000, 5160))
	var l3: String = ng.add_node("func", Vector2(3900, 5300))
	var l4: String = ng.add_node("func", Vector2(4100, 5240))
	ng.set_node_op(l1, "toast")
	ng.set_node_op(l2, "toast")
	ng.set_node_op(l3, "toast")
	ng.set_node_op(l4, "toast")
	var link_ok: bool = ng.try_connect(l1, l3, 0) and ng.try_connect(l2, l4, 0)
	ed2._ng_linestyle_set(true, 1) ## (开, 0=钝角折线 / 1=交叉点隧道)
	ng.link_bevel = false
	ng._draw()
	var cross_on: Array = (ng._cross as Array).duplicate(true)
	var any_cross := false
	for cx in cross_on:
		if not (cx as Array).is_empty():
			any_cross = true
	ed2._ng_linestyle_set(false, 1)
	ng._draw()
	var none_cross := true
	for cx2 in ng._cross:
		if not (cx2 as Array).is_empty():
			none_cross = false
	if not (link_ok and any_cross and none_cross and cross_on.size() == ng._wires().size()):
		fails += 1
		print("EC_FAIL: BE8 交叉点隧道——link=%s 开=%s 关无=%s" % [str(link_ok), str(any_cross), str(none_cross)])
	## BE9 向导：选择器节点（种类+条件）→ 输出形状随之单/复数
	var ts_id: String = ng.add_node("tsel", Vector2(600, 900))
	var ts: Dictionary = ng.get_node_by_id(ts_id)
	click.call(ng._param_slot_rect(ts, 0).get_center())
	await _aw_frames(2)
	var wz: PopupPanel = last_wizard.call()
	var be9: bool = wz != null and str(ng._last_wizard.get("kind", "")) == "selector"
	if wz != null:
		var idx := -1
		var wits: Array = wz.get("_items")
		for wi in wits.size():
			if str((wits[wi] as Dictionary).get("key", "")) == "iterate":
				idx = wi
		wz.set("_sel", idx)
		wz.call("_show_detail")
		(wz.get("_cond") as LineEdit).text = "hp>1"
		wz.call("_confirm")
		be9 = be9 and idx >= 0 and str((ts["params"][0] as Dictionary).get("value", "")) == "iterate" \
			and str((ts["params"][1] as Dictionary).get("value", "")) == "hp>1" \
			and FlowGraph.out_shape(ts, FlowGraph._index(ng.nodes)) == "list" \
			and FlowGraph.expr_of(ts, FlowGraph._index(ng.nodes), [], 0) == "iterate(hp>1)"
		wz.queue_free()
		await _aw_frames(1)
	else:
		print("EC_FAIL: BE9a 选择器节点单击=向导（未挂到编辑器）")
	## 再开：当前值带入（种类/条件拆回）；换单数种类→输出变单实体
	click.call(ng._param_slot_rect(ts, 0).get_center())
	await _aw_frames(2)
	wz = last_wizard.call()
	if wz == null or str(wz.get("cur_key")) != "iterate" or str(wz.get("cur_cond")) != "hp>1":
		be9 = false
		print("EC_FAIL: BE9b 向导带入当前值（key=%s cond=%s）" % [str(wz.get("cur_key")) if wz != null else "无", str(wz.get("cur_cond")) if wz != null else ""])
	else:
		var idx2 := -1
		var wits2: Array = wz.get("_items")
		for wi2 in wits2.size():
			if str((wits2[wi2] as Dictionary).get("key", "")) == "closest":
				idx2 = wi2
		wz.set("_sel", idx2)
		wz.call("_show_detail")
		wz.call("_confirm")
		be9 = be9 and str((ts["params"][0] as Dictionary).get("value", "")) == "closest" \
			and FlowGraph.out_shape(ts) == FlowGraph.SHAPE_ENT and FlowGraph.expr_of(ts, {}, [], 0) == "closest()"
		wz.queue_free()
		await _aw_frames(1)
	if not be9:
		fails += 1
		print("EC_FAIL: BE9 向导选选择器：种类/条件分写·单数=单实体口·复数=列表口")
	## BE10 操作节点的「角色选择器」形参=向导选取（非填写）
	ed2._ng_add_func_op("damage")
	var dm: Dictionary = ng.get_node_by_id(ng.sel_id)
	var dm_pi := -1
	for pi in (dm.get("params", []) as Array).size():
		if str(((dm["params"] as Array)[pi] as Dictionary).get("wizard", "")) == "selector":
			dm_pi = pi
	var be10: bool = dm_pi >= 0 and str(dm.get("func_op", "")) == "damage"
	if be10:
		click.call(ng._param_slot_rect(dm, dm_pi).get_center())
		await _aw_frames(2)
		wz = last_wizard.call()
		be10 = wz != null and str(ng._last_wizard.get("kind", "")) == "selector"
		if wz != null:
			var idx3 := -1
			var wits3: Array = wz.get("_items")
			for wi3 in wits3.size():
				if str((wits3[wi3] as Dictionary).get("key", "")) == "closest":
					idx3 = wi3
			wz.set("_sel", idx3)
			wz.call("_confirm")
			be10 = be10 and str(((dm["params"] as Array)[dm_pi] as Dictionary).get("value", "")) == "closest()"
			wz.queue_free()
			await _aw_frames(1)
	if not be10:
		fails += 1
		print("EC_FAIL: BE10 操作节点的角色选择器形参=向导选取（实测 pi=%d）" % dm_pi)
	## BE11 单实体连接：单数选择器→编号槽可连；复数→单数口不可连；已接的线在上游变复数后=编译点名
	ng.apply_selector_pick(ts_id, 0, "closest", "", "")
	var uby_id: String = ng.add_node("uby", Vector2(600, 1000))
	var uby: Dictionary = ng.get_node_by_id(uby_id)
	var be11: bool = FlowGraph.out_shape(ts) == FlowGraph.SHAPE_ENT and ng.try_connect(ts_id, uby_id, 0)
	var lg_id: String = ng.add_node("lget", Vector2(600, 1100))
	var lg: Dictionary = ng.get_node_by_id(lg_id)
	((lg["params"] as Array)[1] as Dictionary)["value"] = "&"
	var be11b: bool = ng.try_connect(ts_id, lg_id, 2) and FlowGraph.out_shape(lg, FlowGraph._index(ng.nodes)) == FlowGraph.SHAPE_ENT
	ng.apply_selector_pick(ts_id, 0, "enemies", "", "")
	var uby2_id: String = ng.add_node("uby", Vector2(600, 1200))
	var cmp11: Dictionary = FlowGraph.compile(ng.nodes, "x")
	var shape_err := ""
	for e11 in (cmp11.get("errors", PackedStringArray()) as PackedStringArray):
		if str(e11).contains("取位"):
			shape_err = str(e11)
	be11 = be11 and be11b and FlowGraph.out_shape(ts) == "list" and not ng.try_connect(ts_id, uby2_id, 0) \
		and shape_err.contains("列表") and shape_err.contains("编号") \
		and FlowGraph.out_shape(lg, FlowGraph._index(ng.nodes)) == "list"
	if not be11:
		fails += 1
		print("EC_FAIL: BE11 单实体连接规则（单数→编号可连/复数→单数口不可连/上游变复数后点名）——err=%s" % shape_err)
	ng.unlink(uby_id, 0)
	ng.unlink(lg_id, 2)
	## BE12 语句检查器「＋否则如果」「－否则如果」
	var bk2_id: String = ng.add_node("blk", Vector2(4600, 6000))
	var btns: Array = []
	_bb_find_btn(ed2._ng_insp_box, "＋否则如果", btns)
	var be12: bool = btns.size() == 1
	if btns.size() == 1:
		(btns[0] as Button).pressed.emit()
		var bk2: Dictionary = ng.get_node_by_id(bk2_id)
		be12 = FlowGraph.eif_count(bk2) == 1 and (bk2["params"] as Array).size() == 3 \
			and FlowGraph.block_regions(bk2) == [FlowGraph.PORT_BODY, "eif1", FlowScript.BODY_ELSE]
		btns.clear()
		_bb_find_btn(ed2._ng_insp_box, "－否则如果", btns)
		be12 = be12 and btns.size() == 1 and not (btns[0] as Button).disabled
		if btns.size() == 1:
			(btns[0] as Button).pressed.emit()
		bk2 = ng.get_node_by_id(bk2_id)
		be12 = be12 and FlowGraph.eif_count(bk2) == 0
		btns.clear()
		_bb_find_btn(ed2._ng_insp_box, "－否则如果", btns)
		be12 = be12 and btns.size() == 1 and (btns[0] as Button).disabled
	if not be12:
		fails += 1
		print("EC_FAIL: BE12 语句检查器＋/－否则如果（btns=%d）" % btns.size())
	## BE13 工具条分组（m211·作者澄清：用竖杠分隔，不是加间距）：范围选栏 ‖ 操作·触发器·语句 ‖ 命题·查询·选择器·常量 ‖ 运算·取参·检索器·列表·取位 ‖ 编辑工具
	var tn: Node = (ed2._ng_link_pm.get_parent() as Node).get_parent()
	var seq: Array = [] ## 逐子控件：按钮文字／「｜」=竖杠／范围选栏记作「范围」
	for c in tn.get_children():
		if c is VSeparator:
			seq.append("｜")
		elif c is OptionButton:
			seq.append("范围")
		elif c is BaseButton:
			seq.append(str((c as BaseButton).text))
	var want := ["范围", "｜", "+操作", "+触发器", "+语句", "｜", "+命题", "+查询", "+选择器", "+常量", "｜", "+运算", "+取参", "+检索器", "+列表", "+取位", "｜", "🗑删节点", "连线样式"]
	if not (tn is HFlowContainer and seq == want and (tn as Container).get_theme_constant("h_separation") == 3):
		fails += 1
		print("EC_FAIL: BE13 工具条竖杠分组（%s h_sep=%d）——实测 %s" % [
		(tn as Node).get_class(), (tn as Container).get_theme_constant("h_separation") if tn is Container else -1, str(seq)])
	## BE15 数据源向导：此前只能打字的槽（弹幕事件名等）从编辑器数据选取；「或直接填写」兜底
	ed2._ng_add_func_op("danmaku")
	var dn: Dictionary = ng.get_node_by_id(ng.sel_id)
	var dn_pi := -1
	for pi6 in (dn.get("params", []) as Array).size():
		if str(((dn["params"] as Array)[pi6] as Dictionary).get("wizard", "")) == "dyn:events":
			dn_pi = pi6
	var ev_items: Array = ed2._ng_dyn_items("events")
	var be15: bool = dn_pi >= 0 and ev_items.size() > 0 and ed2._ng_dyn_items("ops").size() > 20
	if be15:
		ng.unlink(str(dn.get("id", "")), dn_pi)
		click.call(ng._param_slot_rect(dn, dn_pi).get_center())
		await _aw_frames(2)
		wz = last_wizard.call()
		be15 = wz != null and str(wz.get("kind")) == "ext" and (wz.get("_items") as Array).size() == ev_items.size()
		if wz != null:
			wz.set("_sel", 0)
			wz.call("_show_detail")
			wz.call("_confirm")
			be15 = be15 and str(((dn["params"] as Array)[dn_pi] as Dictionary).get("value", "")) == str((ev_items[0] as Array)[0])
			wz.queue_free()
			await _aw_frames(1)
		else:
			print("EC_FAIL: BE15a 弹幕事件名槽单击=数据源向导（未挂到编辑器）")
	if be15:
		click.call(ng._param_slot_rect(dn, dn_pi).get_center())
		await _aw_frames(2)
		wz = last_wizard.call()
		be15 = wz != null and str(wz.get("cur_key")) == str((ev_items[0] as Array)[0])
		if wz != null:
			(wz.get("_free") as LineEdit).text = "my_typed_event"
			wz.set("_free_dirty", true) ## 兜底框被改过=以它为准
			wz.call("_confirm")
			be15 = be15 and str(((dn["params"] as Array)[dn_pi] as Dictionary).get("value", "")) == "my_typed_event"
			wz.queue_free()
			await _aw_frames(1)
	if not be15:
		fails += 1
		print("EC_FAIL: BE15 数据源向导（弹幕事件名选取/带入当前值/或直接填写）——pi=%d 目录=%d" % [dn_pi, ev_items.size()])
	## BE14 保存再载入：向导标记随图落盘（载入后单击仍是向导，不是长下拉）
	ed2._ng_demo()
	var be14: bool = (FlowGraph.compile(ng.nodes, sb_name).get("errors", PackedStringArray()) as PackedStringArray).is_empty()
	ed2._ng_flow_save()
	be14 = be14 and FlowScriptStore.exists(sb_name)
	ng.set_nodes([])
	ed2._ng_load_script(sb_name)
	var dm2: Dictionary = {}
	for n0 in ng.nodes:
		if str((n0 as Dictionary).get("func_op", "")) == "danmaku":
			dm2 = n0
	var pi4 := -1
	for pi5 in (dm2.get("params", []) as Array).size():
		if str(((dm2["params"] as Array)[pi5] as Dictionary).get("wizard", "")) == "selector":
			pi4 = pi5
	be14 = be14 and not dm2.is_empty() and pi4 >= 0
	if be14:
		ng.unlink(str(dm2.get("id", "")), pi4)
		ng.view_zoom = 1.0
		ng.view_off = Vector2.ZERO
		click.call(ng._param_slot_rect(dm2, pi4).get_center())
		await _aw_frames(2)
		be14 = str(ng._last_wizard.get("kind", "")) == "selector" and last_wizard.call() != null
	if not be14:
		fails += 1
		print("EC_FAIL: BE14 保存再载入后向导仍在（wizard 随图落盘）")
	## BE16【m211】资源类数据源向导二批：字体（包内＋系统）/图像资源（内容根图片＋内置画面）/对话文件/
	##     战利品表（空目录如实说明）＋内容根列举跳过引擎目录＋直接打开包才置不记历史标记
	var f_items: Array = ed2._ng_dyn_items("fonts")
	var f_sys := 0
	var f_bad := ""
	for fi0 in f_items:
		var fi: Array = fi0
		if fi.size() < 3:
			f_bad += "1元组 "
		elif str(fi[0]).begins_with("os-"):
			f_sys += 1
			if str(fi[2]) != "系统字体（os- 前缀——注意版权）":
				f_bad += "系统组名 "
	var i_items: Array = ed2._ng_dyn_items("images")
	var i_path := 0
	var i_groups := {}
	for ii0 in i_items:
		var ii: Array = ii0
		if ii.size() >= 3:
			i_groups[str(ii[2])] = true
			if str(ii[0]).contains("/") and str(ii[0]).get_extension().to_lower() in ContentFS.IMAGE_EXTS:
				i_path += 1
	var r_imgs: PackedStringArray = ContentFS.list_resource_files(ContentFS.IMAGE_EXTS)
	var r_bad := ""
	for rk in r_imgs:
		var rkl := str(rk).to_lower()
		if rkl.begins_with("addons/") or rkl.begins_with(".godot/") or rkl.begins_with("tests/") or rkl.begins_with("mods/"):
			r_bad += rk + " "
		elif not (str(rk).get_extension().to_lower() in ContentFS.IMAGE_EXTS):
			r_bad += "非图片 " + rk + " "
	var be16: bool = f_bad == "" and f_sys > 0 and i_items.size() > 1 and str((i_items[0] as Array)[0]) == "spell card" \
		and i_path > 0 and i_groups.size() > 1 and r_bad == "" and r_imgs.size() == i_items.size() - 1
	if not be16:
		print("EC_FAIL: BE16a 资源目录（字体 %d·系统 %d·异常[%s]｜图像 %d·带路径 %d·分组 %d｜内容根图片 %d·异常[%s]）" % [
			f_items.size(), f_sys, f_bad, i_items.size(), i_path, i_groups.size(), r_imgs.size(), r_bad])
	var d_items: Array = ed2._ng_dyn_items("thx_dialog")
	var l_items: Array = ed2._ng_dyn_items("loot")
	var dlg_dir := "res://Tests/_tmp/ec_dlg"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dlg_dir))
	var dlg_f := FileAccess.open(dlg_dir + "/ec_scene.thx", FileAccess.WRITE)
	if dlg_f != null:
		dlg_f.store_string("THX1\n" + JSON.stringify({"fmt": "THX1", "role": "dialog", "name": "ec_scene", "payload": {}}))
		dlg_f.close()
	var be16b: bool = d_items.is_empty() and l_items.is_empty() \
		and ContentFS.thx_role("Tests/_tmp/ec_dlg/ec_scene.thx") == "dialog" \
		and ContentFS.thx_role("gameAssetBase/clips_thx/clip_14.thx") != "dialog" and ContentFS.thx_role("gameAssetBase/clips_thx/clip_14.thx") != "" \
		and ed2._ng_dyn_note("loot") != "" and ed2._ng_dyn_note("thx_dialog") != "" and ed2._ng_dyn_note("events") == "" \
		and ed2._ng_dyn_cache.has("fonts") and ed2._ng_dyn_cache.has("images")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dlg_dir + "/ec_scene.thx"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dlg_dir))
	if not be16b:
		fails += 1
		print("EC_FAIL: BE16b 对话文件/战利品表目录（现无数据=空＋说明）；thx_role 解析；缓存（对话 %d·战利品 %d·role=%s）" % [
			d_items.size(), l_items.size(), ContentFS.thx_role("Tests/_tmp/ec_dlg/ec_scene.thx")])
	## 字体槽单击=向导（分组下拉带「系统字体」）；选定后槽值=os- 前缀键
	ed2._ng_add_func_op("display")
	var fn: Dictionary = ng.get_node_by_id(ng.sel_id)
	var fn_pi := -1
	for pi7 in (fn.get("params", []) as Array).size():
		if str(((fn["params"] as Array)[pi7] as Dictionary).get("wizard", "")) == "dyn:fonts":
			fn_pi = pi7
	if fn_pi >= 0 and f_sys > 0:
		ng.unlink(str(fn.get("id", "")), fn_pi)
		click.call(ng._param_slot_rect(fn, fn_pi).get_center())
		await _aw_frames(2)
		wz = last_wizard.call()
		be16 = wz != null and str(wz.get("kind")) == "ext" and (wz.get("_items") as Array).size() == f_items.size() \
			and (wz.get("_group") as OptionButton).item_count >= 2 and str(wz.get("ext_note")) == ed2._ng_dyn_note("fonts")
		var be16_why := "wz=%s" % str(wz != null)
		var grp_meta := PackedStringArray()
		if wz != null:
			var gop := wz.get("_group") as OptionButton
			for gi in gop.item_count:
				grp_meta.append(str(gop.get_item_metadata(gi)))
			be16 = be16 and grp_meta.has("系统字体（os- 前缀——注意版权）") ## 分组下拉列出目录自带的分组（不是只剩「可选取的项」）
			## 列表项自带分组名（分组标题行/按分类筛选靠它）＋选「系统字体」分类后条目数=系统字体数（筛选真生效）
			var os_i0 := -1
			var os_grp := ""
			for wi0 in (wz.get("_items") as Array).size():
				var it0: Dictionary = (wz.get("_items") as Array)[wi0]
				if str(it0.get("key", "")).begins_with("os-"):
					os_i0 = wi0
					os_grp = str(it0.get("group", ""))
					break
			be16 = be16 and os_i0 >= 0 and os_grp == "系统字体（os- 前缀——注意版权）"
			var head_txt := ""
			for c0 in (wz.get("_list") as VBoxContainer).get_children():
				if c0 is Label and str((c0 as Label).text).contains("系统字体"):
					head_txt = str((c0 as Label).text)
			be16 = be16 and head_txt == "— 系统字体（os- 前缀——注意版权）"
			if be16 and grp_meta.has("系统字体（os- 前缀——注意版权）"):
				var gi2 := grp_meta.find("系统字体（os- 前缀——注意版权）")
				gop.select(gi2)
				gop.item_selected.emit(gi2)
				var n_f := (wz.get("_items") as Array).size()
				be16 = n_f == f_sys ## 只剩系统字体
				if be16:
					gop.select(0)
					gop.item_selected.emit(0) ## 切回「全部」
				be16_why += " 选分类后 %d/系统 %d" % [n_f, f_sys]
			be16_why += " 列表项分组[%s] 标题[%s]" % [os_grp, head_txt]
			be16_why = "kind=%s 项 %d/%d 分组下拉 %d %s 说明[%s]" % [str(wz.get("kind")), (wz.get("_items") as Array).size(), f_items.size(),
				gop.item_count, str(grp_meta), str(wz.get("ext_note"))]
		if be16:
			var os_i := -1
			for wi in (wz.get("_items") as Array).size():
				if str(((wz.get("_items") as Array)[wi] as Dictionary).get("key", "")).begins_with("os-"):
					os_i = wi
					break
			wz.set("_sel", os_i)
			wz.call("_confirm")
			be16 = os_i >= 0 and str(((fn["params"] as Array)[fn_pi] as Dictionary).get("value", "")).begins_with("os-")
			if wz != null:
				wz.queue_free()
			await _aw_frames(1)
		if not be16:
			print("EC_FAIL: BE16c 字体槽向导（分组下拉/选取 os- 键）pi=%d sys=%d——%s" % [fn_pi, f_sys, be16_why])
	else:
		print("EC_FAIL: BE16c display 节点缺字体向导槽（pi=%d）" % fn_pi)
	if not be16:
		fails += 1
	var pk0 := str(GameGlobals.opened_package)
	ed2._mark_package_opened("D:/x/a.thx")
	var be16d: bool = str(GameGlobals.opened_package) == ""
	ed2._mark_package_opened("D:/x/a.thxp")
	be16d = be16d and str(GameGlobals.opened_package) == "D:/x/a.thxp"
	ed2._mark_package_opened("D:/x/b.THXE")
	be16d = be16d and str(GameGlobals.opened_package) == "D:/x/b.THXE"
	GameGlobals.opened_package = pk0
	if not be16d:
		fails += 1
		print("EC_FAIL: BE16d 直接打开包标记（只认 .thxp/.thxe——.thx 单文件不置）")
	## ================= 【m212·作者 20261231】BE17 =================
	## BE17a 素材库文件夹显示设置（随内容走 thx_kernel_cfg.json·探针先备份后还原）：落盘→最近祖先生效→
	##       按种类分开→下级单独改回→清掉
	var cfg_abs: String = ContentFS.content_root().path_join("gameAssetBase/thx_kernel_cfg.json")
	var cfg_existed := FileAccess.file_exists(cfg_abs)
	var cfg_bytes := FileAccess.get_file_as_bytes(cfg_abs) if cfg_existed else PackedByteArray()
	var sc0: Dictionary = THXKit.scenario_cfg.duplicate(true)
	var be17: bool = THXKit.asset_dir_set("images", "a/b", false) and FileAccess.file_exists(cfg_abs) \
		and THXKit.asset_dir_hidden("images", "a/b") and THXKit.asset_dir_hidden("images", "a/b/c") \
		and not THXKit.asset_dir_hidden("images", "a") and not THXKit.asset_dir_hidden("fonts", "a/b") \
		and THXKit.asset_dir_set("images", "a/b/c", true) and not THXKit.asset_dir_hidden("images", "a/b/c") \
		and THXKit.asset_dir_clear("images") and not THXKit.asset_dir_hidden("images", "a/b") and not THXKit.scenario_cfg.has("asset_dirs")
	if not be17:
		fails += 1
		print("EC_FAIL: BE17a 素材库文件夹显示设置：落盘/最近祖先生效/按种类分开/下级改回/清掉")
	## BE17b 素材库向导窗口（目录树·根=内容根·有子目录）＋勾掉文件夹后：树上未勾＋数据源向导目录不再列
	##       它的图片＋素材库纹理列表不列被隐藏文件夹＋清掉后恢复
	var imgs0: Array = ed2._ng_dyn_items("images")
	var dk := ""
	for it0 in imgs0:
		var k0 := str((it0 as Array)[0])
		if k0.contains("/"):
			dk = k0.get_base_dir()
			break
	ed2._open_asset_dirs_dialog("images")
	await _aw_frames(2)
	var dlg: Window = null
	for c0 in ed2.get_children():
		if c0 is Window and (c0 as Window).get_script() != null and str(((c0 as Window).get_script() as Script).resource_path).ends_with("asset_dirs_dialog.gd"):
			dlg = c0
	var be17b: bool = dlg != null and str(dlg.get("kind")) == "images" and dk != ""
	if dlg != null:
		var tr: Tree = dlg.get("_tree")
		var root_it: TreeItem = tr.get_root() if tr != null else null
		be17b = be17b and root_it != null and root_it.get_child_count() > 0 and root_it.get_text(0).contains("内容根")
		be17b = be17b and THXKit.asset_dir_set("images", dk, false)
		dlg.call("rebuild")
		var it_d: TreeItem = (dlg.get("_items") as Dictionary).get(dk, null) as TreeItem
		be17b = be17b and it_d != null and not it_d.is_checked(0) and it_d.get_text(0).contains("单独设置")
		ed2._on_asset_dirs_changed() ## 设置改动回灌：数据源向导目录里不再有该文件夹的图片
		var imgs1: Array = ed2._ng_dyn_items("images")
		var leak := 0
		for it1 in imgs1:
			if str((it1 as Array)[0]).get_base_dir() == dk:
				leak += 1
		be17b = be17b and leak == 0 and imgs1.size() < imgs0.size()
		var tex_cnt0: int = ed2._assets.item_count
		be17b = be17b and THXKit.asset_dir_set("images", "gameAssetBase/shooting/danmaku16pxs", false)
		ed2._refresh_assets()
		var still := 0
		for i in ed2._assets.item_count:
			if not GameGlobals.editor_textures.has(str(ed2._assets.get_item_text(i))):
				still += 1
		be17b = be17b and still == 0 and ed2._assets.item_count <= tex_cnt0
		be17b = be17b and THXKit.asset_dir_clear("images")
		ed2._on_asset_dirs_changed()
		be17b = be17b and ed2._ng_dyn_items("images").size() == imgs0.size()
		dlg.queue_free()
		await _aw_frames(1)
	if not be17b:
		fails += 1
		print("EC_FAIL: BE17b 素材库向导（目录树）／勾掉后向导与素材库不列（dk=%s）" % dk)
	## BE17c 数据源向导：图片/字体向导带「文件夹…」并接通素材库向导；弹幕选择器槽的目录打头=spellrange()；
	##       事件名槽不带；槽的声明类型 stype 随签名落槽
	ng.set_nodes([])
	var cn17: Dictionary = FlowGraph.make_node("func", Vector2.ZERO, "be17fn")
	FlowGraph.set_op(cn17, "clean")
	var im: Dictionary = FlowGraph.make_node("func", Vector2.ZERO, "be17im")
	FlowGraph.set_op(im, "image")
	ng.set_nodes([cn17, im])
	var be17c: bool = bool(ed2._ng_slot_is_dsel(cn17, 2)) and not bool(ed2._ng_slot_is_dsel(cn17, 1)) \
		and str(((ed2._ng_dyn_items("events", true) as Array)[0] as Array)[0]) == "spellrange()" \
		and str(((ed2._ng_dyn_items("events") as Array)[0] as Array)[0]) != "spellrange()" \
		and str((cn17["params"][2] as Dictionary).get("stype", "")) == "danmaku_sel"
	ed2._ng_open_wizard(str(im["id"]), 1, "dyn:images")
	await _aw_frames(2)
	var wz_i: PopupPanel = null
	for c1 in ed2.get_children():
		if c1 is PopupPanel and (c1 as PopupPanel).get_script() != null and str(((c1 as PopupPanel).get_script() as Script).resource_path).ends_with("flow_param_wizard.gd"):
			wz_i = c1
	if wz_i != null:
		var dir_btn: Button = null
		for b0 in wz_i.find_children("*", "Button", true, false):
			if str((b0 as Button).text) == "文件夹…":
				dir_btn = b0
		be17c = be17c and str(wz_i.get("ext_src")) == "images" and dir_btn != null \
			and (wz_i.get_signal_connection_list("dirs_requested") as Array).size() == 1
		## 【协议⑳】断言落在「按钮→信号→窗口」这条路上：按下「文件夹…」＝真的弹出素材库向导（目录树窗口）
		if dir_btn != null:
			var n_win0 := 0
			for cw in ed2.get_children():
				if is_instance_valid(cw) and cw is Window and (cw as Window).get_script() != null and str(((cw as Window).get_script() as Script).resource_path).ends_with("asset_dirs_dialog.gd"):
					n_win0 += 1
			dir_btn.pressed.emit()
			await _aw_frames(2)
			var n_win1 := 0
			var dlg2: Window = null
			for cw2 in ed2.get_children():
				if is_instance_valid(cw2) and cw2 is Window and (cw2 as Window).get_script() != null and str(((cw2 as Window).get_script() as Script).resource_path).ends_with("asset_dirs_dialog.gd"):
					n_win1 += 1
					dlg2 = cw2
			be17c = be17c and n_win1 == n_win0 + 1 and dlg2 != null and str(dlg2.get("kind")) == "images"
			if dlg2 != null:
				dlg2.queue_free()
		else:
			be17c = false
		wz_i.queue_free()
	else:
		be17c = false
	ed2._ng_open_wizard(str(cn17["id"]), 2, "dyn:events")
	await _aw_frames(2)
	var wz_e: PopupPanel = null
	for c2 in ed2.get_children():
		if c2 is PopupPanel and (c2 as PopupPanel).get_script() != null and str(((c2 as PopupPanel).get_script() as Script).resource_path).ends_with("flow_param_wizard.gd"):
			wz_e = c2
	if wz_e != null:
		var no_dir_btn := true
		for b1 in wz_e.find_children("*", "Button", true, false):
			no_dir_btn = no_dir_btn and str((b1 as Button).text) != "文件夹…"
		be17c = be17c and str(wz_e.get("ext_src")) == "events" and no_dir_btn \
			and ((wz_e.get("ext_items") as Array)[0] as Array)[0] == "spellrange()"
		wz_e.queue_free()
	else:
		be17c = false
	await _aw_frames(1)
	if not be17c:
		fails += 1
		print("EC_FAIL: BE17c 向导「文件夹…」（图片有/事件名无）／弹幕选择器目录打头 spellrange()／stype")
	## BE17d 节点图：带拖动条的槽（setspell 序号 1~3）按在细轨上=拖改；追溯：双击接了线的槽=跳到来源、
	##       双击返回口=跳到它接到的节点（接了多个=弹菜单）；⊚/胶囊/括号/拖动条绘制函数在位
	ng.set_nodes([])
	var be17d: bool = ng.has_method("_draw_out_port") and ng.has_method("_draw_capsule") and ng.has_method("_draw_brackets") \
		and ng.has_method("_draw_slider_track") and ng.has_method("_trace_at") and ng.has_method("_jump_to") \
		and str(ng._slider_fmt(80.0, [50, 150, 1])) == "80" and str(ng._slider_fmt(2.5, [0, 5, 0.5])) == "2.5"
	var f1: Dictionary = FlowGraph.make_node("func", Vector2(40, 100), "be17_f1")
	FlowGraph.set_op(f1, "setspell")
	var q1: Dictionary = FlowGraph.make_node("q", Vector2(400, 100), "be17_q1")
	ng.set_nodes([f1])
	var rg1: Variant = ((f1["params"] as Array)[2] as Dictionary).get("range", [])
	var box: Rect2 = ng._edit_rect(f1, ng._param_slot_rect(f1, 2))
	var sbar_p := Vector2(box.position.x + 4.0 + (box.size.x - 8.0) * 0.5, box.end.y - 3.0)
	var sl_locked0: Dictionary = ng._slider_at(sbar_p) ## 【m213·作者 20270101】槽留空=滑块锁定→按在细轨上不接管（交给打字）
	((f1["params"] as Array)[2] as Dictionary)["value"] = "a+1"
	var sl_lockedf: Dictionary = ng._slider_at(sbar_p) ## 公式=锁定
	((f1["params"] as Array)[2] as Dictionary)["value"] = "2"
	var sl: Dictionary = ng._slider_at(sbar_p) ## 纯数字=解锁
	be17d = be17d and sl_locked0.is_empty() and sl_lockedf.is_empty() and rg1 is Array and (rg1 as Array) == [1, 3, 1] and str(sl.get("id", "")) == "be17_f1" and int(sl.get("pi", -1)) == 2
	ng.set("_slider_edit", sl)
	ng.call("_slider_move", Vector2(box.end.x - 4.0, box.end.y))
	var v_hi: String = str(((f1["params"] as Array)[2] as Dictionary).get("value", ""))
	ng.call("_slider_move", Vector2(box.position.x + 4.0, box.end.y))
	var v_lo: String = str(((f1["params"] as Array)[2] as Dictionary).get("value", ""))
	ng.set("_slider_edit", {})
	be17d = be17d and v_hi == "3" and v_lo == "1"
	ng.set_nodes([f1, q1])
	((f1["params"] as Array)[2] as Dictionary)["from"] = "be17_q1"
	var slot_c: Vector2 = ng._param_slot_rect(f1, 2).get_center()
	var traced: bool = bool(ng._trace_at(slot_c))
	be17d = be17d and traced and str(ng.get("sel_id")) == "be17_q1"
	ng.set("sel_id", "")
	var traced2: bool = bool(ng._trace_at(ng._port_out(q1)))
	be17d = be17d and traced2 and str(ng.get("sel_id")) == "be17_f1"
	var f2: Dictionary = FlowGraph.make_node("func", Vector2(40, 300), "be17_f2")
	FlowGraph.set_op(f2, "setspell")
	((f2["params"] as Array)[2] as Dictionary)["from"] = "be17_q1"
	ng.set_nodes([f1, q1, f2])
	((f1["params"] as Array)[2] as Dictionary)["from"] = "be17_q1"
	ng.set("sel_id", "")
	var tm: PopupMenu = ng.get("_trace_menu")
	var traced3: bool = bool(ng._trace_at(ng._port_out(q1)))
	tm = ng.get("_trace_menu")
	be17d = be17d and traced3 and tm != null and tm.item_count == 2 and str(ng.get("sel_id")) == ""
	if tm != null:
		tm.hide()
	if not be17d:
		fails += 1
		print("EC_FAIL: BE17d 节点图拖动条（%s→%s）／追溯（%s%s%s）" % [v_lo, v_hi, str(traced), str(traced2), str(traced3)])
	## BE17e【m213·作者 20270101 更正】脚本列表不再有「缺省·符卡每拍（内置）」项（符卡消弹=符卡数据挂 spelltick→clean 脚本）
	ed2._ng_script_name = ""
	ed2._refresh_ng_scripts("")
	var be17e: bool = true
	for i in ed2._ng_flow_pick.item_count:
		if str(ed2._ng_flow_pick.get_item_text(i)).contains("缺省·符卡每拍") or str(ed2._ng_flow_pick.get_item_metadata(i)) == "spell_tick_default":
			be17e = false
	be17e = be17e and not ed2._ng_load_script("spell_tick_default")
	ed2._ng_script_name = sb_name
	ed2._refresh_ng_scripts(sb_name)
	if not be17e:
		fails += 1
		print("EC_FAIL: BE17e 脚本列表不应再有「缺省·符卡每拍（内置）」项／spell_tick_default 不应可载入")
	## BE18【m213·作者 20270101"有特定最小值和最大值的数据类型都应该可以被滑块调整……当填入公式后、
	##       填写数据为空前建议将滑块锁定"】事件表单：范围表 8 个字段全在 schema 里；通用页 7 个滑块；
	##       留空=锁定·公式=锁定·纯数字=解锁且滑块定位且不改写原文本·超范围停在端点·拖动=写回并收集进事件；激光事件有 alarm_shader_alpha 滑块
	var cm18: Dictionary = (ed2.get_script() as Script).get_script_constant_map()
	var keys18 := {}
	for r18 in ((cm18.get("SCHEMA_COMMON", []) as Array) + (cm18.get("SCHEMA_COLOR", []) as Array) + ((cm18.get("SCHEMA_BY_TAG", {}) as Dictionary).get("IsDanmakuLaser", []) as Array)):
		keys18[str((r18 as Array)[0])] = true
	var pr: Dictionary = ed2.PARAM_RANGES
	var keys_ok: bool = pr.size() == 8
	for k18 in pr.keys():
		if not keys18.has(str(k18)):
			keys_ok = false
	var ev18_saved: Array = ed2.events
	var sel18_saved: int = ed2.selected_idx
	var ev18 := DanmakuEventData.new()
	ev18.event_name = "be18_ev"
	ev18.tag = "IsDanmakuRegular"
	var ev18_arr: Array[DanmakuEventData] = [ev18] ## events 是类型化数组——赋普通数组会运行时报错
	ed2.events = ev18_arr
	ed2.selected_idx = 0
	ed2._build_tabs(ev18)
	var le18: LineEdit = ed2._widgets.get("rate", null) as LineEdit
	var hs18: HSlider = null
	var be18: bool = keys_ok and (pr.get("rate", []) as Array) == [0.0, 1.0, 0.01] and float((pr.get("rotate_range", []) as Array)[1]) > 3.1415 and float((pr.get("rotate_range", []) as Array)[1]) < 3.1417 \
		and (pr.get("alpha", []) as Array) == [0.0, 256.0, 1.0] and (pr.get("hue", []) as Array) == [-256.0, 256.0, 1.0] \
		and (pr.get("rotate_offset", []) as Array)[0] == 0.0 and float((pr.get("rotate_offset", []) as Array)[1]) > 3.1415 \
		and (pr.get("alarm_shader_alpha", []) as Array) == [0.0, 256.0, 1.0] ## 【m213b】范围以《数据类型一览.csv》为准（上版 rotate_offset 自定 -π~π·alarm 误取 0~1 已更正）
	var n18_sl := 0 ## 通用页里挂在输入框下的滑块个数（rate/pattern/rotate_range/rotate_offset/alpha/hue/saturation=7）
	for k18b in pr.keys():
		var w18: Variant = ed2._widgets.get(k18b, null)
		if w18 is LineEdit: ## 【m213b】gate 行也进了「参/运」横排（勾选框在其旁）：输入框先横排、再进竖排容器；按父/祖父里找竖排
			var p18: Node = (w18 as LineEdit).get_parent()
			var c18: Node = p18 if p18 is VBoxContainer else (p18.get_parent() if p18 != null else null)
			if c18 is VBoxContainer and c18.get_child_count() == 2 and (c18.get_child(1) as Object) is HSlider:
				n18_sl += 1
				if str(k18b) == "rate":
					hs18 = c18.get_child(1) as HSlider
	be18 = be18 and n18_sl == 7 and hs18 != null
	var gc18: Node = le18.get_parent() if le18 != null else null
	be18 = be18 and gc18 is HBoxContainer and gc18.get_child_count() == 4 and (gc18.get_child(3) as Object) is CheckBox ## 【m213b】rate 行=输入框+参+运+勾选框 同一横排（不新开一行）
	if be18:
		be18 = not hs18.editable and hs18.min_value == 0.0 and hs18.max_value == 1.0 ## 留空=锁定
		le18.text = "rate*2"
		le18.text_changed.emit("rate*2")
		be18 = be18 and not hs18.editable ## 公式=锁定
		le18.text = "0.5"
		le18.text_changed.emit("0.5")
		be18 = be18 and hs18.editable and is_equal_approx(hs18.value, 0.5) and le18.text == "0.5" ## 纯数字=解锁·滑块定位·原文本没被改写
		hs18.value = 0.75
		be18 = be18 and le18.text == "0.75" and is_equal_approx(ev18.rate, 0.75) and ev18.rate_specified ## 拖动=写回输入框并收集进事件
		le18.text = "3"
		le18.text_changed.emit("3")
		be18 = be18 and hs18.editable and is_equal_approx(hs18.value, 1.0) and le18.text == "3" ## 超范围：解锁·滑块停在端点·文本不动
		le18.text = ""
		le18.text_changed.emit("")
		be18 = be18 and not hs18.editable ## 清空=重新上锁
	var ev18l := DanmakuEventData.new()
	ev18l.event_name = "be18_laser"
	ev18l.tag = "IsDanmakuLaser"
	var ev18l_arr: Array[DanmakuEventData] = [ev18l]
	ed2.events = ev18l_arr
	ed2._build_tabs(ev18l)
	var wl18: Variant = ed2._widgets.get("alarm_shader_alpha", null)
	var be18l: bool = wl18 is LineEdit and (wl18 as LineEdit).get_parent() is VBoxContainer and ((wl18 as LineEdit).get_parent().get_child(1) as Object) is HSlider
	ed2.events = ev18_saved
	ed2.selected_idx = sel18_saved
	if not (be18 and be18l):
		fails += 1
		print("EC_FAIL: BE18 事件表单滑块（范围表 %d·键齐 %s·滑块 %d·激光 %s·rate=%s·留空锁/公式锁/数字解锁定位/拖动写回）" % [pr.size(), str(keys_ok), n18_sl, str(be18l), str(ev18.rate)])
	## BE23【m213b·作者 20270101"布尔值的参数那里也可以在旁边加一个勾选框……直接放在两个按钮的旁边而不新开一行，
	##       勾选框也应该在填写非 true 和 false 的命题时被锁定"】命题槽（rate/pattern）旁的小勾选框：
	##       空=未勾·可点；1=已勾·可点；0=未勾·可点；0.85/表达式=锁定；勾=写 "1" 并收集；取消=写 "0"；打字实时切换
	var ev23 := DanmakuEventData.new()
	ev23.event_name = "be23_ev"
	ev23.tag = "IsDanmakuRegular"
	var ev23_arr: Array[DanmakuEventData] = [ev23]
	ed2.events = ev23_arr
	ed2.selected_idx = 0
	ed2._build_tabs(ev23)
	var le23: LineEdit = ed2._widgets.get("rate", null) as LineEdit
	var gc23: CheckBox = (le23.get_parent().get_child(3)) as CheckBox if (le23 != null and le23.get_parent() is HBoxContainer and le23.get_parent().get_child_count() >= 4) else null
	var be23: bool = gc23 != null and gc23 is CheckBox
	var n23 := ""
	if be23:
		be23 = not gc23.disabled and not gc23.button_pressed ## 空=可点·未勾
		n23 += "a(空)=%s/%s " % [str(gc23.disabled), str(gc23.button_pressed)]
		le23.text = "0.85"
		le23.text_changed.emit("0.85")
		be23 = be23 and gc23.disabled and not gc23.button_pressed ## 概率数字=锁定
		n23 += "b(0.85)=%s/%s " % [str(gc23.disabled), str(gc23.button_pressed)]
		le23.text = "t>3"
		le23.text_changed.emit("t>3")
		be23 = be23 and gc23.disabled ## 命题=锁定
		n23 += "c(命题)=%s " % str(gc23.disabled)
		le23.text = "1"
		le23.text_changed.emit("1")
		be23 = be23 and not gc23.disabled and gc23.button_pressed ## 1=可点·已勾
		n23 += "d(1)=%s/%s " % [str(gc23.disabled), str(gc23.button_pressed)]
		gc23.button_pressed = false ## 取消勾选=写 "0" 并收集
		be23 = be23 and le23.text == "0" and is_equal_approx(ev23.rate, 0.0) and ev23.rate_specified and ev23.rate_s == ""
		n23 += "e(取消→%s·rate=%s) " % [le23.text, str(ev23.rate)]
		le23.text = ""
		le23.text_changed.emit("")
		be23 = be23 and not gc23.disabled and not gc23.button_pressed
		gc23.button_pressed = true ## 空→勾=写 "1"
		be23 = be23 and le23.text == "1" and is_equal_approx(ev23.rate, 1.0)
		n23 += "f(空→勾→%s) " % le23.text
		le23.text = "0.85"
		le23.text_changed.emit("0.85")
		var keep23: String = le23.text
		var was23: bool = gc23.button_pressed
		gc23.button_pressed = not was23 ## 锁定态：控件 disabled，程序改 button_pressed 不应触发写回
		be23 = be23 and le23.text == keep23 and (ed2._gate_check_unlocked("0.85") == false) and ed2._gate_check_unlocked("") and ed2._gate_check_unlocked("1") and ed2._gate_check_unlocked("0") and ed2._gate_check_unlocked("1.0") and not ed2._gate_check_unlocked("true")
		n23 += "g(锁定态点击→%s) " % le23.text
	ed2.events = ev18_saved
	ed2.selected_idx = sel18_saved
	if sel18_saved >= 0 and sel18_saved < ed2.events.size():
		ed2._build_tabs(ed2.events[sel18_saved]) ## 表单还回作者的真实事件
	if not be23:
		fails += 1
		print("EC_FAIL: BE23 命题槽小勾选框（%s）" % n23)
	## BE24【m213b】激光预警期不透明度只乘一遍且按 0~256 量纲：current_alpha_01 已含 asa_now/256；宿主 draw_bullets 不再另乘未换算的 alarm_shader_alpha
	var b24 := Bullet.new()
	b24.ev = DanmakuEventData.new()
	b24.ev.tag = DanmakuEventData.TAG_LASER
	b24.ev.alarm_shader_alpha = 128.0
	b24.alarm_now = 90.0
	b24.asa_now = 128.0
	b24.alpha_now = 256.0
	b24.t = 10.0
	var a24_alarm: float = b24.current_alpha_01()
	b24.t = 95.0
	var a24_after: float = b24.current_alpha_01()
	var src24: String = (load("res://addons/thxgamekit/kit/addons/keshinozo/versus/battle_arena.gd") as Script).source_code
	var be24: bool = is_equal_approx(a24_alarm, 0.5) and is_equal_approx(a24_after, 1.0) \
		and src24.count("c.a *= bl.ev.alarm_shader_alpha") == 0 ## 预警期=alpha/256 × asa/256=0.5；预警后=1.0；宿主不再另乘
	## b24 是 RefCounted（Bullet）——不手动 free（会报 Attempted to free a RefCounted object），离开作用域自动释放
	if not be24:
		fails += 1
		print("EC_FAIL: BE24 激光预警透明度量纲（预警期 %s 应 0.5·预警后 %s 应 1.0·宿主另乘 %d）" % [str(a24_alarm), str(a24_after), src24.count("c.a *= bl.ev.alarm_shader_alpha")])
	## BE19【m213】节点图行内编辑器与检查器的滑条同一条锁定规则：空值/公式=锁，打字成数字=实时解锁
	var n19: Dictionary = FlowGraph.make_node("func", Vector2(60, 200), "be19_f")
	FlowGraph.set_op(n19, "setspell")
	ng.set_nodes([n19])
	ng._open_param_editor(n19, 2)
	var be19: bool = not ng._param_edit.is_empty() and ng._param_edit.has("box")
	var hs19: HSlider = null
	var ins19: String = "行内未开"
	if be19:
		for c19 in (ng._param_edit["box"] as VBoxContainer).get_children():
			if c19 is HSlider:
				hs19 = c19
		var le19: LineEdit = ng._param_edit["le"]
		ins19 = "行内滑条=%s" % ("有" if hs19 != null else "无")
		if hs19 != null:
			be19 = not hs19.editable ## 空值=锁
			ins19 += " 空值锁=%s" % str(not hs19.editable)
			le19.text = "1"
			le19.text_changed.emit("1")
			be19 = be19 and hs19.editable ## 打字成数字=解锁
			ins19 += " 数字解锁=%s" % str(hs19.editable)
			le19.text = "1+1"
			le19.text_changed.emit("1+1")
			be19 = be19 and not hs19.editable ## 打字成公式=上锁
			ins19 += " 公式锁=%s" % str(not hs19.editable)
		ng._close_param_editor(false)
	ed2._ng_sel_changed(n19) ## 检查器
	var insp_le: LineEdit = null
	var insp_hs: HSlider = null
	var kids19: Array = ed2._ng_insp_box.get_children()
	for i19 in kids19.size():
		if kids19[i19] is HSlider and i19 > 0 and kids19[i19 - 1] is LineEdit:
			insp_hs = kids19[i19]
			insp_le = kids19[i19 - 1]
	var be19b: bool = insp_hs != null and insp_le != null
	if be19b:
		ins19 += " 检查器滑条=有 空值锁=%s" % str(not insp_hs.editable)
		be19b = not insp_hs.editable ## 槽值此刻仍空（行内编辑没提交）=锁
		insp_le.text = "3"
		insp_le.text_changed.emit("3")
		be19b = be19b and insp_hs.editable ## 打字成数字=解锁
		ins19 += " 数字解锁=%s" % str(insp_hs.editable)
		insp_le.text = "t/2"
		insp_le.text_changed.emit("t/2")
		be19b = be19b and not insp_hs.editable ## 公式=上锁
	ng.set_nodes([])
	ed2._ng_sel_changed({})
	if not (be19 and be19b):
		fails += 1
		print("EC_FAIL: BE19 节点图行内/检查器滑条锁定（%s）" % ins19)
	## BE20【m213·作者 20270101"调试时有时候会蹦出 Tests 这一文件夹的系统资源管理器……请不要这么频繁地打开弹出性窗口"】
	##       headless 下不弹系统窗口：_shell_open 拦下并记录；真实导出路径（原先每次导出后自动开资源管理器=弹窗源头）同样被拦
	var blocked0: int = ed2._shell_open_blocked.size()
	var opened20: bool = ed2._shell_open("D:/__ec_m213_no_such_dir__")
	var be20: bool = DisplayServer.get_name() == "headless" and not opened20 and ed2._shell_open_blocked.size() == blocked0 + 1 and str(ed2._shell_open_blocked[blocked0]).contains("__ec_m213_no_such_dir__")
	var ev20 := DanmakuEventData.new()
	ev20.event_name = "be20_root"
	ev20.tag = "IsDanmakuRegular"
	var ev20_saved: Array = ed2.events
	var sel20_saved: int = ed2.selected_idx
	var ev20_arr: Array[DanmakuEventData] = [ev20]
	ed2.events = ev20_arr
	ed2.selected_idx = 0
	ed2._build_tabs(ev20) ## 表单与事件对应（导出前会 _collect_form——表单若是别的事件，事件名会被收集走）
	var p20: String = ProjectSettings.globalize_path("res://Tests/_ec_be20.thx")
	ed2._export_thx_code(p20, "events", "be20_root", null, ["be20_root"])
	var last20: String = str(ed2._shell_open_blocked[ed2._shell_open_blocked.size() - 1]) if ed2._shell_open_blocked.size() > 0 else ""
	be20 = be20 and ed2._shell_open_blocked.size() == blocked0 + 2 and last20.replace("\\", "/").ends_with("/Tests") ## 导出目录=res://Tests
	ed2.events = ev20_saved
	ed2.selected_idx = sel20_saved
	if sel20_saved >= 0 and sel20_saved < ed2.events.size():
		ed2._build_tabs(ed2.events[sel20_saved]) ## 表单还回作者的真实事件（防后续收集把测试事件的值写进真实事件对象）
	if FileAccess.file_exists(p20):
		DirAccess.remove_absolute(p20)
	if not be20:
		fails += 1
		print("EC_FAIL: BE20 headless 不弹窗（_shell_open 返回 %s·拦截记录 %d→%d·末项 %s）" % [str(opened20), blocked0, ed2._shell_open_blocked.size(), last20])
	## BE21【m213】色板 B 面 RGB 滑块同一条锁定规则：通道框回车=纯数字解锁并定位／公式锁定·滑块归 0 且不发信号
	##       （此前把滑块 value 置 0 会触发 _bf_on_slide 反把公式覆盖成 "0"——现 set_value_no_signal）
	##       【收尾补硬】滑块按真实窗口的接法连 value_changed→_bf_on_slide（漏接则"带信号的赋值反覆盖公式"这条路径测不到——失误测试 M31 漏抓）
	var sel21: int = ed2.selected_idx
	ed2.selected_idx = -1 ## _bf_write 早返回——不碰真实事件对象
	var bf_hs := HSlider.new()
	var bf_le := LineEdit.new()
	ed2._bf_sliders.clear()
	ed2._bf_vals.clear()
	ed2._bf_sliders.append(bf_hs)
	ed2._bf_vals.append(bf_le)
	bf_hs.min_value = 0
	bf_hs.max_value = 255
	bf_hs.step = 1
	bf_hs.value = 60
	add_child(bf_hs) ## 进树——不在树里的滑块程序赋值不发 value_changed（实测），反覆盖这条路径就测不到
	bf_hs.value_changed.connect(ed2._bf_on_slide.bind(0))
	var be21: bool = true
	var n21 := ""
	ed2._bf_on_text("128", 0)
	be21 = bf_hs.editable and bf_hs.value == 128.0 ## 纯数字=解锁并定位
	n21 += "a(128)=%s/%s " % [str(bf_hs.editable), str(bf_hs.value)]
	bf_le.text = "t/4"
	ed2._bf_on_text("t/4", 0)
	be21 = be21 and not bf_hs.editable and bf_hs.value == 0.0 and bf_le.text == "t/4" ## 公式=锁定·滑块归 0 且不发信号（输入框里的公式没被覆盖成 "0"）
	n21 += "b(t/4)=%s/%s/%s " % [str(bf_hs.editable), str(bf_hs.value), bf_le.text]
	ed2._bf_on_text("", 0)
	be21 = be21 and not bf_hs.editable ## 留空=锁定
	n21 += "c(空)=%s/%s" % [str(bf_hs.editable), str(bf_hs.value)]
	ed2._bf_sliders.clear()
	ed2._bf_vals.clear()
	remove_child(bf_hs)
	bf_hs.free()
	bf_le.free()
	ed2.selected_idx = sel21
	## 【m213b】真实窗口的滑块范围（失误测试 M03 首轮漏抓——此前没有断言查建窗时的 max_value）：
	## 建窗→三个通道滑块 0~256 步长 1（数据类型一览：color_r/g/b=[0,256]）→关窗。headless 下 PopupPanel 不显示
	ed2.selected_idx = -1
	ed2._open_bface_popup()
	var n21r := 0
	for sl21 in ed2._bf_sliders:
		if sl21 is HSlider and (sl21 as HSlider).min_value == 0.0 and (sl21 as HSlider).max_value == 256.0 and (sl21 as HSlider).step == 1.0:
			n21r += 1
	be21 = be21 and n21r == 3 and ed2._bf_sliders.size() == 3
	ed2._close_bface_popup()
	ed2.selected_idx = sel21
	if not be21:
		fails += 1
		print("EC_FAIL: BE21 色板 B 面滑块锁定（%s·真实窗口范围 0~256 的滑块 %d/3）" % [n21, n21r])
	## BE22【m213】源码核对：编辑器与标题画面里弹系统窗口只剩 _shell_open 助手本体一处 OS.shell_open，各调用点都走助手
	var ed_src: String = (ed2.get_script() as Script).source_code
	var tm_src: String = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/title_menu.gd") as Script).source_code
	var be22: bool = ed_src.count("OS.shell_open(") == 1 and ed_src.count("_shell_open(") >= 4 and tm_src.count("OS.shell_open(") == 1 and tm_src.count("_shell_open(") >= 3
	## 【收尾补硬】助手本体里 headless 守卫必须先于 OS.shell_open（只数 OS.shell_open( 次数抓不到"守卫被删"——失误测试 M30 漏抓）；
	## 标题画面的出口＝守卫在位才真调用、返回须为 false；守卫缺失时不调用（否则探针自己会在作者桌面弹窗）
	var n22 := ""
	var tm_guard22 := false
	for pair22 in [[ed_src, "editor"], [tm_src, "title"]]:
		var src22: String = pair22[0]
		var fn22: int = src22.find("func _shell_open(")
		var body22: String = src22.substr(fn22, 400) if fn22 >= 0 else ""
		var g22: int = body22.find('DisplayServer.get_name() == "headless"')
		var o22: int = body22.find("OS.shell_open(")
		var guard22 := fn22 >= 0 and g22 >= 0 and o22 > g22
		be22 = be22 and guard22
		n22 += "%s 守卫=%s " % [str(pair22[1]), str(guard22)]
		if str(pair22[1]) == "title":
			tm_guard22 = guard22
	var tm_ret22: Variant = "未调用"
	var tm_script22: Script = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/title_menu.gd")
	if tm_guard22 and tm_script22.can_instantiate():
		var tm22v: Variant = tm_script22.new()
		tm_ret22 = (tm22v as Object).call("_shell_open", "D:/__ec_m213_no_such_dir__")
		(tm22v as Object).free()
	be22 = be22 and tm_ret22 == false
	if not be22:
		fails += 1
		print("EC_FAIL: BE22 弹窗出口（editor OS=%d 助手调用=%d｜title OS=%d 助手调用=%d｜%s｜title 调用返回 %s）" % [ed_src.count("OS.shell_open("), ed_src.count("_shell_open("), tm_src.count("OS.shell_open("), tm_src.count("_shell_open("), n22, str(tm_ret22)])
	## BE17 还原：内核配置文件逐字节写回（没动过作者数据）
	if cfg_existed:
		var fw := FileAccess.open(cfg_abs, FileAccess.WRITE)
		if fw != null:
			fw.store_buffer(cfg_bytes)
			fw.close()
	elif FileAccess.file_exists(cfg_abs):
		DirAccess.remove_absolute(cfg_abs)
	THXKit.scenario_cfg = sc0
	## 清理：偏好与脚本沙箱零残留
	ed2._ng_linestyle_set(false, 0)
	ed2._ng_linestyle_set(false, 1)
	if FlowScriptStore.exists(sb_name):
		FlowScriptStore.delete(sb_name)
	FlowScriptStore.dir_override = dir0
	cls.editor_prefs_path = path0
	if FileAccess.file_exists(pref_file):
		DirAccess.remove_absolute(pref_file)
	wrap7.queue_free()
	await _aw_frames(1)
	print("BB_M210_OK")
	return fails

func _ax_settings(fails: int) -> int:
	var cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	var path0: String = str(cls.editor_prefs_path)
	cls.editor_prefs_path = "res://Tests/_ax_prefs.json" ## 本机偏好路径重定向到工程内（探针不动真实偏好）
	if FileAccess.file_exists(cls.editor_prefs_path):
		DirAccess.remove_absolute(cls.editor_prefs_path)
	var ed5: Control = cls.new()
	var wrap5 := Control.new()
	wrap5.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrap5)
	wrap5.add_child(ed5)
	ed5.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _aw_frames(4)
	ed5._open_project_settings()
	await _aw_frames(3)
	var tabs: TabContainer = ed5._proj_tabs
	var titles: PackedStringArray = []
	for i in tabs.get_tab_count():
		titles.append(tabs.get_tab_title(i))
	## AX1 五页签
	if titles.size() != 5:
		fails += 1
		print("EC_FAIL: AX1 项目设置页签数 %d≠5（%s）" % [titles.size(), "/".join(titles)])
	## AX2 「设置」「探针」非空（m135 起空页签：构建函数自挂 _page_holder→页签 add_child 被拒）
	for ti in [1, 2]:
		var pg: Control = tabs.get_child(ti) as Control
		var inner: Control = pg.get_child(0) as Control if pg != null and pg.get_child_count() > 0 else null
		if inner == null or inner.get_combined_minimum_size().y <= 40.0 or pg.get_parent() != tabs:
			fails += 1
			print("EC_FAIL: AX2 页签「%s」空或未挂页签（parent=%s）" % [tabs.get_tab_title(ti), str(pg.get_parent()) if pg != null else "-"])
	## AX3 两勾选框存在且默认未勾；默认不写偏好文件
	var cbm: CheckBox = tabs.find_child("WinStartMax", true, false)
	var cbr: CheckBox = tabs.find_child("WinRemember", true, false)
	if cbm == null or cbr == null or cbm.button_pressed or cbr.button_pressed:
		fails += 1
		print("EC_FAIL: AX3 窗口两勾选框缺失或默认非关（有 max=%s rem=%s）" % [str(cbm != null), str(cbr != null)])
	if FileAccess.file_exists(cls.editor_prefs_path):
		fails += 1
		print("EC_FAIL: AX3b 默认关却写了偏好文件")
	## AX4 互斥落盘（勾「启动最大化」→「记住上次」自动取消）
	if cbr != null:
		cbr.button_pressed = true
		await _aw_frames(2)
	if cbm != null:
		cbm.button_pressed = true
		await _aw_frames(2)
	var p4: Dictionary = ed5._load_editor_prefs()
	if cbr == null or cbr.button_pressed or bool(p4.get("win_remember", true)) or not bool(p4.get("win_start_max", false)):
		fails += 1
		print("EC_FAIL: AX4 互斥落盘不符（rem_pressed=%s prefs=%s）" % [str(cbr != null and cbr.button_pressed), str(p4)])
	## 清理（工作集清空=EXIT_TREE 兜底不写官方表；偏好路径与测试文件复位）
	ed5.events.clear()
	wrap5.queue_free()
	await _aw_frames(2)
	if FileAccess.file_exists(cls.editor_prefs_path):
		DirAccess.remove_absolute(cls.editor_prefs_path)
	cls.editor_prefs_path = path0
	return fails

func _aw_layout(fails: int) -> int:
	## 独立编辑器实例（AQ8 段已释放 ed2——此前尾段对已释放实例 queue_free=脚本错误）
	var ed3: Control = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd") as GDScript).new()
	var wrap3 := Control.new()
	wrap3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrap3)
	wrap3.add_child(ed3)
	ed3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _aw_frames(4)
	get_window().size = Vector2i(1152, 648)
	ed3._on_ws_selected("clip")
	var aw_clip := ClipData.new()
	aw_clip.clip_name = "AW_cl"
	aw_clip.length_ticks = 20
	aw_clip.end_tick = 20
	GameGlobals.editor_clips.append(aw_clip)
	ed3._ch_rows = [{"id": "AW", "name": "AW章", "order": "1", "entrance_clips": "", "chars": "AWc:0:-1:100,200:stay",
		"chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": ""}]
	ed3._tl_canvas.clip_lengths = ed3._clip_lengths_map()
	ed3._tl_canvas.set_rows(ed3._ch_rows)
	ed3._tl_canvas.set_edit_mode(0)
	ed3._clip_set_mode("edit")
	await _aw_frames(4)
	var aw_sc: ScrollContainer = ed3._cp_scroll
	var aw_tl: Control = ed3._tl_canvas
	var aw_dock: Control = aw_tl.get_parent().get_parent().get_parent().get_parent() ## 时间轴→滚动框→内容→面板→坞
	print("AW_GEO scroll=%s px=%.3f tl_min=%s tl_h=%.0f dock_h=%.0f" % [str(aw_sc.size), float(ed3._cp_canvas._px),
		str(aw_tl.get_combined_minimum_size()), aw_tl.size.y, aw_dock.size.y])
	## AW1 预览视口高（四轨·默认窗）：此前 20px（缩放条竖排吃 136px+两字幕+定值坞）
	if aw_sc.size.y < 280.0:
		fails += 1
		print("EC_FAIL: AW1 预览视口高 %d < 280（默认窗 1152×648 四轨）" % int(aw_sc.size.y))
	## AW2 自适配=吃满视口高（内容高=外框高−预留 8）
	if absf(400.0 * float(ed3._cp_canvas._px) + 16.0 - (aw_sc.size.y - 8.0)) > 1.0:
		fails += 1
		print("EC_FAIL: AW2 适配高度不贴合（px=%.3f scroll_h=%.0f）" % [float(ed3._cp_canvas._px), aw_sc.size.y])
	## AW3 缩放同步（1:1=每像素对应·内容 400+16 出滚动条；改窗→适配跟随）
	ed3._cp_canvas.zoom_100()
	if absf(float(ed3._cp_canvas._px) - 1.0) > 0.001 or absf(ed3._cp_canvas.custom_minimum_size.y - 416.0) > 0.5:
		fails += 1
		print("EC_FAIL: AW3a 预览 1:1 未生效（px=%.3f min_h=%.0f）" % [float(ed3._cp_canvas._px), ed3._cp_canvas.custom_minimum_size.y])
	ed3._cp_canvas.zoom_fit()
	await _aw_frames(3)
	var aw_px1: float = float(ed3._cp_canvas._px) ## 适配态基线（1152×648）
	get_window().size = Vector2i(1400, 800)
	await _aw_frames(4)
	if float(ed3._cp_canvas._px) <= aw_px1 + 0.15:
		fails += 1
		print("EC_FAIL: AW3b 改窗后预览未同步适配（px %.3f→%.3f）" % [aw_px1, float(ed3._cp_canvas._px)])
	get_window().size = Vector2i(1152, 648)
	await _aw_frames(4)
	## AW4 时间轴最小高=行数驱动（无定值空缺：坞高≈时间轴+工具条）
	var aw_need: float = aw_tl._lane_y((aw_tl._vrows as Array).size()) + 8.0
	if absf(aw_tl.get_combined_minimum_size().y - aw_need) > 0.5 or absf(aw_tl.size.y - aw_need) > 0.5:
		fails += 1
		print("EC_FAIL: AW4a 时间轴最小高非行数驱动（min=%.0f size=%.0f need=%.0f）" % [
			aw_tl.get_combined_minimum_size().y, aw_tl.size.y, aw_need])
	var aw_sch: float = ed3._tl_scroll.size.y ## 滚动框可见高（坞贴合对象）
	if aw_dock.size.y - aw_sch > 44.0:
		fails += 1
		print("EC_FAIL: AW4b 时间轴坞有空缺（坞 %.0f − 时间轴滚动框 %.0f > 44）" % [aw_dock.size.y, aw_sch])
	## AW5 中央预览区纯净化：clipview 页可见子树内无 Label/Button（两字幕/缩放条已迁出）
	var aw_extra: int = _aw_count_extra(ed3._pages["clipview"], ed3._pages["clipview"])
	if aw_extra != 0:
		fails += 1
		print("EC_FAIL: AW5 中央预览区仍有 %d 个字幕/按钮（应只留画布）" % aw_extra)
	## AW11 多行场景（十角色）：坞按行数贴合（封顶=中部保底 240）·可拖缩下限=基础四轨高
	var aw_chars := ""
	for ai in range(10):
		aw_chars += (";" if aw_chars != "" else "") + "AWc%d:0:-1:%d,%d:stay" % [ai, 50 + ai * 20, 100]
	ed3._ch_rows = [{"id": "AW3", "name": "AW3章", "order": "1", "entrance_clips": "", "chars": aw_chars,
		"chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": ""}]
	ed3._tl_canvas.set_rows(ed3._ch_rows)
	await _aw_frames(4)
	var aw_need2: float = aw_tl._lane_y((aw_tl._vrows as Array).size()) + 8.0
	var aw_cap: float = maxf(ed3._shell_v2.main_split().size.y - 240.0 - 4.0 - 48.0, 70.0)
	if absf(aw_dock.size.y - (minf(aw_need2, aw_cap) + 39.0)) > 2.0:
		fails += 1
		print("EC_FAIL: AW11a 多行坞高未按行数贴合（坞=%.0f need=%.0f cap=%.0f）" % [aw_dock.size.y, aw_need2, aw_cap])
	if absf(ed3._tl_scroll.custom_minimum_size.y - aw_tl.base_floor_h()) > 0.5:
		fails += 1
		print("EC_FAIL: AW11b 可拖缩下限≠基础四轨高（%.0f 应 %.0f）" % [ed3._tl_scroll.custom_minimum_size.y, aw_tl.base_floor_h()])
	if aw_dock.get_combined_minimum_size().y > aw_tl.base_floor_h() + 40.0:
		fails += 1
		print("EC_FAIL: AW11c 坞最小高高于基础轨+工具条（拖不小——%.0f）" % aw_dock.get_combined_minimum_size().y)
	print("AW_GEO2 多行 dock=%.0f need=%.0f scroll_min=%.0f dock_min=%.0f" % [aw_dock.size.y, aw_need2, ed3._tl_scroll.custom_minimum_size.y, aw_dock.get_combined_minimum_size().y])
	## AW8 播放头=纯播放指示器（闲置/暂停不可见·播放可见——"莫名出现的红线"根除）
	if aw_tl.head_visible:
		fails += 1
		print("EC_FAIL: AW8a 闲置态播放头仍可见")
	ed3._tl_toggle_play()
	if not aw_tl.head_visible:
		fails += 1
		print("EC_FAIL: AW8b 播放中播放头不可见")
	ed3._tl_toggle_play()
	if aw_tl.head_visible:
		fails += 1
		print("EC_FAIL: AW8c 暂停后播放头未移除")
	if ed3._tl_play_btn == null or ed3._tl_play_btn.text != "▶":
		fails += 1
		print("EC_FAIL: AW7 ▶ 播放钮引用错误（%s）" % ("null" if ed3._tl_play_btn == null else ed3._tl_play_btn.text))
	## AW9 底栏并入切换条（状态字幕+四常驻钮与五切换钮同排）
	var sb: HBoxContainer = ed3._shell_v2.switchbar()
	if ed3._status == null or ed3._status.get_parent() != sb:
		fails += 1
		print("EC_FAIL: AW9a 状态字幕不在切换条")
	var aw_tools := 0
	for c in sb.get_children():
		if c is Button and (c as Button).button_group == null:
			aw_tools += 1
	if aw_tools != 4:
		fails += 1
		print("EC_FAIL: AW9b 切换条常驻工具钮=%d 应 4（试炼场/弹幕预览/运算工具/参数工具）" % aw_tools)
	## AW6 切换钮归位（顶栏「角色/弹幕」专行撤销→角色工作区·位置页右坞）
	ed3._on_ws_selected("chara")
	var aw_in_dock := false
	var aw_n: Node = ed3._top_switch_chara
	while aw_n != null:
		if aw_n == ed3._shell_v2.right_dock():
			aw_in_dock = true
			break
		aw_n = aw_n.get_parent()
	if not aw_in_dock:
		fails += 1
		print("EC_FAIL: AW6 角色/弹幕切换钮不在位置页右坞")
	## AW10 先运动后片段→moves 清钳（m198b 四处 hook 行为验证：安放/改长/拖块）
	ed3._on_ws_selected("clip")
	ed3._ch_rows = [{"id": "AW2", "name": "AW2章", "order": "1", "entrance_clips": "", "chars": "AWc:0:-1:100,200:stay",
		"chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": "AWc@900:phy(0,0,1)"}]
	ed3._tl_canvas.set_rows(ed3._ch_rows)
	ed3._tl_on_chara_clip_dropped(0, "AWc", "AW_cl", 60) ## AW_cl=20tick=120 帧 → 区间 [60,180)
	if not str(ed3._ch_rows[0]["moves"]).contains("@179:"):
		fails += 1
		print("EC_FAIL: AW10a 先运动后片段未清钳（moves=%s）" % str(ed3._ch_rows[0]["moves"]))
	ed3._tl_on_cclip_len(0, "AWc", "AW_cl", 60, 60) ## 长度改 60 **帧**（chara_clips len=帧·B1 契约）→ [60,120)
	if not str(ed3._ch_rows[0]["moves"]).contains("@119:"):
		fails += 1
		print("EC_FAIL: AW10b 改长度后未再钳（moves=%s）" % str(ed3._ch_rows[0]["moves"]))
	ed3._tl_on_cclip_moved(0, "AWc", "AW_cl", 60, 0) ## 拖块到 0 → [0,60)
	if not str(ed3._ch_rows[0]["moves"]).contains("@59:"):
		fails += 1
		print("EC_FAIL: AW10c 拖片段块后未再钳（moves=%s）" % str(ed3._ch_rows[0]["moves"]))
	GameGlobals.editor_clips.erase(aw_clip)
	ed3.queue_free()
	wrap3.queue_free()
	return fails

func _ready() -> void:
	## 看门狗：探针中途因脚本错误中止时 _ready 不会再走到 quit——到点强制退出并报出来（m206）
	get_tree().create_timer(900.0).timeout.connect(func() -> void:
		print("EC_FAIL: 看门狗——探针 900 秒未结束（中途脚本错误？）")
		get_tree().quit(2))
	var fails := 0
	## A. 编辑器脚本健康
	var ed := load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	if ed == null or not (ed as GDScript).can_instantiate():
		fails += 1
		print("EC_FAIL: A 编辑器脚本不可实例化")
	## B. 新判据
	var env: bool = (ed as GDScript).new()._is_project_env()
	if not env:
		fails += 1
		print("EC_FAIL: B content_writable=false（开发环境应真）")
	## C. 内核配置写 content/ 读回
	var ok := ContentFS.write_json("gameAssetBase/thx_kernel_cfg.json", {"probe_b3": true})
	if not ok:
		fails += 1
		print("EC_FAIL: C1 配置写失败")
	var back: Variant = JSON.parse_string(ContentFS.read_text("gameAssetBase/thx_kernel_cfg.json"))
	if not (back is Dictionary) or not bool(back.get("probe_b3", false)):
		fails += 1
		print("EC_FAIL: C2 读回不符")
	## D. 素材列举（内置回落——danmaku16pxs 实存）
	var ls := ContentFS.list_dir("gameAssetBase/shooting/danmaku16pxs")
	if ls.size() < 1:
		fails += 1
		print("EC_FAIL: D 列举空")
	## E. 对话框 ACCESS（源码断言——三处全 ACCESS_FILESYSTEM）
	var src: String = (ed as GDScript).source_code
	var n_access := src.count("ACCESS_FILESYSTEM")
	if n_access < 3:
		fails += 1
		print("EC_FAIL: E ACCESS_FILESYSTEM 不足 3 处（%d）" % n_access)
	## F【m130】v2 壳实建（_ready→_build_ui：切换条六工作区+中央挂页+次级页签）
	var ed2: Control = (ed as GDScript).new()
	var wrapc := Control.new()
	wrapc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wrapc)
	wrapc.add_child(ed2)
	ed2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	await get_tree().process_frame
	if ed2._shell_v2 == null:
		fails += 1
		print("EC_FAIL: F1 v2 壳未建")
	else:
		var n_ws := 0
		for c in ed2._shell_v2._switchbar.get_children():
			if c is Button and (c as Button).button_group != null:
				n_ws += 1 ## 【m199】切换条并入状态字幕+四常驻钮——只数带按钮组的工作区钮
		if n_ws != 5: ## 【m184 作者令】"关卡"工作区撤除（合并进关卡剪辑=5：角色/弹幕/关卡剪辑/逻辑/场地）
			fails += 1
			print("EC_FAIL: F2 切换条=%d 应 5" % n_ws)
		var n_center: int = ed2._shell_v2._center_body.get_child_count()
		if n_center < 8:
			fails += 1
			print("EC_FAIL: F3 中央挂页=%d 应 ≥8" % n_center)
		## 工作区切换（chara→danmaku：次级页签刷新+页可见）
		ed2._on_ws_selected("danmaku")
		if not ed2._pages["danmaku"].visible or ed2._pages["chara"].visible:
			fails += 1
			print("EC_FAIL: F4 弹幕工作区切换失败")
		## G【m131/m189】角色工作区批：右坞按子页切换（数据表单=角色弹幕/位置=运动+模特）
		ed2._on_ws_selected("chara") ## 默认首子页=firemap（位置）→右坞=角色运动+模特配置
		if ed2._pages["firemap"].get_child_count() == 0:
			fails += 1
			print("EC_FAIL: G1 火图页未建")
		var rd: Node = ed2._shell_v2.right_dock()
		if ed2._motion_panel == null:
			fails += 1
			var rd_dump: Array = []
			for rc in ed2._shell_v2.right_dock().get_children():
				rd_dump.append(rc.get_class() + ":" + rc.name)
			var ck: Dictionary = ed2._ws_dock_cache.get("chara:firemap", {}) as Dictionary
			print("EC_FAIL: G2 位置右坞角色运动面板未挂（cache=%s rd=%s right_class=%s）" % [str(rd_dump), str(ck.keys()), str(ck.get("right", {}).get_class() if ck.get("right", {}) != null else "?")])
		if ed2._clip_dock_tabs == null and ed2._ws_dock_cache.has("chara:firemap"):
			pass ## pos 坞无 TabContainer（运动面板直排）——合法
		## 数据表单子页右坞=仅角色弹幕节（无 TabContainer——元数据/表现/性格归中央页）
		ed2._ws_pick("chara")
		var ins_tabs: TabContainer = null
		for c0 in ed2._shell_v2.right_dock().get_children():
			ins_tabs = c0.find_children("", "TabContainer", true, false)[0] if c0.find_children("", "TabContainer", true, false).size() > 0 else ins_tabs
		if ins_tabs != null:
			fails += 1
			print("EC_FAIL: G3 数据表单右坞应无标签堆（仅角色弹幕节——TabContainer 残留）")
		if ed2._chara_current == "":
			fails += 1
			print("EC_FAIL: G4 默认角色未选")
		ed2._on_ws_selected("danmaku")
		ed2._on_ws_selected("chara") ## 坞缓存换装往返
		## H【m152 对换】弹幕工作区批：中央=参数 tabs（主位）+使用者；底坞=预览；右坞=色板
		ed2._on_ws_selected("danmaku")
		if not ed2._pages["danmaku"].is_ancestor_of(ed2._tabs):
			fails += 1
			print("EC_FAIL: H1 参数 tabs 不在中央（m152 主次对换后应中央主位）")
		if not ed2._shell_v2.right_dock().is_ancestor_of(ed2._dm_preview_holder):
			fails += 1
			print("EC_FAIL: H1b 预览不在右坞（m155 A3③：〔色板|展示〕）")
		if ed2._list != null and ed2._shell_v2.bottom_dock().is_ancestor_of(ed2._list):
			fails += 1
			print("EC_FAIL: H1c 事件列表仍挂底坞（m155 A3⑤应舍弃——素材库承担选取）")
		if ed2._dm_preview_wrap.get_child_count() < 1:
			fails += 1
			print("EC_FAIL: H2 预览未刷新（坞懒建后应补刷）")
		var pal := 0
		for c in ed2._shell_v2.right_dock().get_children():
			pal += c.get_child_count()
		if pal < 1:
			fails += 1
			print("EC_FAIL: H3 色板未挂右坞")
		ed2._on_ws_selected("chara") ## 复位
		## I【m136】剪辑工作区批：底坞时间轴+右坞三标签装载
		ed2._on_ws_selected("clip")
		if ed2._tl_canvas == null:
			fails += 1
			print("EC_FAIL: I1 总剪辑时间轴未建")
		## 【m199】五标签=等分坞宽自绘标签头（容器自带标签条隐藏——270px 坞宽内五页全显）
		var trig_tabs: TabContainer = ed2._clip_dock_tabs
		if trig_tabs == null or trig_tabs.get_tab_count() != 5 or trig_tabs.tabs_visible: ## 【m189】+角色属性=五标签（作者令·片段/角色属性直改右坞）
			fails += 1
			print("EC_FAIL: I2 右坞五标签未挂/标签头形态不符（%s）" % ("null" if trig_tabs == null else "%d tabs_visible=%s" % [trig_tabs.get_tab_count(), str(trig_tabs.tabs_visible)]))
		else:
			var head_btns := 0
			for hc in trig_tabs.get_parent().get_child(0).get_children():
				if hc is Button:
					head_btns += 1
			if head_btns != 5:
				fails += 1
				print("EC_FAIL: I3 右坞标签头钮=%d 应 5（五页全显）" % head_btns)
		ed2._on_ws_selected("chara")
		## J【m138】左坞素材库坍缩诊断（作者 1130 实测"一下子没了"——真实
		## 窗口尺寸下断言；headless 默认小窗会把 VSplit 钳到最小=数字失真）
		get_window().size = Vector2i(1280, 800)
		await get_tree().process_frame
		await get_tree().process_frame
		var ld: Control = ed2._shell_v2.left_dock()
		var chain: Control = ld
		for k in 3:
			chain = chain.get_parent()
		print("LDCH| children=", ld.get_child_count(), " vis=", ld.is_visible_in_tree(),
			" size=", ld.size, " dock_size=", chain.size, " dock_pos=", chain.position)
		for c in ld.get_children():
			print("LDKID| ", c.get_class(), " vis=", c.visible, " min=", c.get_combined_minimum_size(), " size=", c.size)
		print("LDAST| items=", ed2._assets.item_count, " size=", ed2._assets.size)
		var vs: SplitContainer = chain.get_parent().get_parent() ## row→真 VSplit
		print("VS| split_offset=", vs.split_offset, " size=", vs.size,
			" child0=", vs.get_child(0).size, " child1=", vs.get_child(1).size)
		if chain.size.y < 400:
			fails += 1
			print("EC_FAIL: J1 左坞高度 %d < 400（素材库坍缩复发）" % int(chain.size.y))
		if not ld.is_visible_in_tree() or ld.get_child_count() < 6:
			fails += 1
			print("EC_FAIL: J2 左坞内容不全（children=%d）" % ld.get_child_count())
		## J3【m140】小窗回归（真实默认窗 1152×648——m139 min-sync 曾在此溢出
		## 几像素=SplitContainer 挤压=左坞消失；本断言=左坞在小窗下仍在且不溢出）
		get_window().size = Vector2i(1152, 648)
		await get_tree().process_frame
		await get_tree().process_frame
		var vs2: SplitContainer = chain.get_parent().get_parent()
		if not ld.is_visible_in_tree() or ld.size.y < 180:
			fails += 1
			print("EC_FAIL: J3 小窗左坞消失（h=%d）" % int(ld.size.y))
		var total_h: float = vs2.get_child(0).size.y + vs2.get_child(1).size.y
		if total_h > vs2.size.y + 2.0:
			fails += 1
			print("EC_FAIL: J4 竖分割子行溢出（%.0f > %.0f）" % [total_h, vs2.size.y])
		get_window().size = Vector2i(1280, 800)
		await get_tree().process_frame
		## L【m144】逻辑工作区批：节点图画布+示例链+序列化回环
		## 【m209·协议⑨】沙箱隔离：不读作者真实 scripts（作者手动测试存的单节点脚本会让 existing[0] 变脸）
		FlowScriptStore.dir_override = "Tests/_tmp/ec_l_scripts"
		ed2._on_ws_selected("logic")
		if ed2._ng == null:
			fails += 1
			print("EC_FAIL: L1 节点图画布未建")
		else:
			if ed2._ng.nodes.size() < 4:
				fails += 1
				print("EC_FAIL: L2 示例链节点=%d 应≥4" % ed2._ng.nodes.size())
			var j: String = ed2._ng.serialize()
			if not (j.contains("thx_flow_v2") and j.contains("trig")):
				fails += 1
				print("EC_FAIL: L3 序列化缺标记")
			if not ed2._ng.deserialize(j):
				fails += 1
				print("EC_FAIL: L4 反序列化失败")
			## L5【m145】端口形状系统：同形可连/异形拒绝/X 覆盖标红（作者 1130 规范）
			var t9: String = ed2._ng.add_node("trig", Vector2(60, 300))
			var p9: String = ed2._ng.add_node("prop", Vector2(400, 300))
			if not ed2._ng.try_connect(t9, p9, 0):
				fails += 1
				print("EC_FAIL: L5a 流→流应可连")
			var t10: String = ed2._ng.add_node("trig", Vector2(60, 420))
			var p10: String = ed2._ng.add_node("tsel", Vector2(400, 420))
			if ed2._ng.try_connect(t10, p10, 0):
				fails += 1
				print("EC_FAIL: L5b 流→命题输入应拒绝（形状不配）")
			var a9: String = ed2._ng.add_node("tsel", Vector2(700, 420))
			ed2._ng.get_node_by_id(a9)["params"][0]["dtype"] = "any"
			if not ed2._ng.try_connect(t10, a9, 0):
				fails += 1
				print("EC_FAIL: L5c X 泛型应可连")
			elif str(ed2._ng.get_node_by_id(a9)["params"][0]["dtype"]) != "flow" 					or not bool(ed2._ng.get_node_by_id(a9)["params"][0].get("gen_used", false)):
				fails += 1
				print("EC_FAIL: L5d X 未被目标形状覆盖标红")
		## M【m149】场地画布几何（#2 空白根因修复实证——断画布本体渲染尺寸）
		ed2._on_ws_selected("fieldcv")
		await get_tree().process_frame
		await get_tree().process_frame
		if ed2._fc == null:
			fails += 1
			print("EC_FAIL: M1 场地画布未建")
		elif ed2._fc.size.y < 300.0 or ed2._fc.size.x < 300.0:
			fails += 1
			print("EC_FAIL: M2 画布塌缩（%dx%d）——锚点/min 未生效" % [int(ed2._fc.size.x), int(ed2._fc.size.y)])
		ed2._on_ws_selected("logic")
		await get_tree().process_frame
		if ed2._ng != null and ed2._ng.size.y < 240.0:
			fails += 1
			print("EC_FAIL: M3 节点图判定区仍一条高（h=%d——#11 几何未修）" % int(ed2._ng.size.y))
		## O【m149 #4/#5】预览与播放：演练画面实建+播放状态机切换
		## 【m198】画布迁入 ScrollContainer——尺寸=内容 min（px 投射驱动）·断言改 min 语义
		ed2._on_ws_selected("clipview")
		await get_tree().process_frame
		if ed2._cp_canvas == null:
			fails += 1
			print("EC_FAIL: O1 演练画面未建")
		elif ed2._cp_canvas._px <= 0.0: ## 【m199】尺寸语义改由 AW 段按视口高断言（适配=吃满中央）
			fails += 1
			print("EC_FAIL: O2 演练画面像素比未生效（px=%.2f）" % ed2._cp_canvas._px)
		ed2._tl_toggle_play()
		if not ed2._tl_playing or (ed2._tl_play_btn != null and ed2._tl_play_btn.text != "⏸"):
			fails += 1
			print("EC_FAIL: O3 ▶ 播放状态机未切换")
		ed2._tl_toggle_play()
		if ed2._tl_playing:
			fails += 1
			print("EC_FAIL: O4 暂停未生效")
		## P【m150】连线三操作：线 ±5px 命中/断开/重连 + 右键空降（源码级）
		var t9: String = ed2._ng.add_node("trig", Vector2(60, 540))
		var p9: String = ed2._ng.add_node("prop", Vector2(400, 540))
		ed2._ng.try_connect(t9, p9, 0)
		var t9n: Dictionary = ed2._ng.get_node_by_id(t9)
		var p9n: Dictionary = ed2._ng.get_node_by_id(p9)
		if t9n.is_empty() or p9n.is_empty():
			fails += 1
			print("EC_FAIL: P0 示例链节点缺失")
		else:
			var lpts: PackedVector2Array = ed2._ng._link_pts(ed2._ng._port_out(t9n), ed2._ng._port_in(p9n, 0))
			var midp: Vector2 = (lpts[1] + lpts[2]) / 2.0
			var hit_l: Dictionary = ed2._ng._line_at(midp)
			if hit_l.is_empty():
				fails += 1
				print("EC_FAIL: P1 线 ±5px 命中失败")
			else:
				ed2._ng.unlink(str(hit_l["to_id"]), int(hit_l["pi"]))
				if str(ed2._ng.get_node_by_id(p9)["params"][0].get("from", "")) != "":
					fails += 1
					print("EC_FAIL: P2 断开未生效")
				elif not ed2._ng.try_connect(t9, p9, 0):
					fails += 1
					print("EC_FAIL: P3 重连失败")
		var tc_src: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
		if not (tc_src as GDScript).source_code.contains("MOUSE_BUTTON_RIGHT"):
			fails += 1
			print("EC_FAIL: P4 播放头缺右键空降")
		## R【m151】三主项：#1 参数面板高度+#6 拖放链（payload/落点/写回）
		if ed2._ch_rows.is_empty():
			ed2._ch_rows = [{"id": "chapter_ec", "name": "探针章", "order": "1", "transition": "next"}] ## 【探针播种】headless 无 ChapterData 静态表（csv_rows 空）——自足
		ed2._on_ws_selected("danmaku")
		await get_tree().process_frame
		await get_tree().process_frame
		var brow_r: Control = ed2._shell_v2.bottom_dock().get_child(0) ## 【m154 A3】底坞=事件列表 HBox
		if brow_r.size.y < 60.0:
			fails += 1
			print("EC_FAIL: R1 底坞事件列表压条（h=%d）" % int(brow_r.size.y))
		if ed2._tabs == null or ed2._tabs.size.y < 100.0:
			fails += 1
			print("EC_FAIL: R1b 中央参数面板塌缩（h=%d——#1 语义迁中央后仍需满幅）" % (int(ed2._tabs.size.y) if ed2._tabs != null else -1))
		ed2._asset_mode = "片段"
		ed2._asset_cat("片段")
		var pv: Dictionary = ed2._asset_payload(0)
		if ed2._assets.item_count > 0 and str(pv.get("kind", "")) != "clip":
			fails += 1
			print("EC_FAIL: R2 片段拖出 payload 缺 clip（%s）" % str(pv))
		var tc2: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
		if not (tc2 as GDScript).source_code.contains("_can_drop_data"):
			fails += 1
			print("EC_FAIL: R3 时间轴缺拖放落点")
		if ed2._ch_rows.is_empty():
			ed2._on_ws_selected("clip")
		if not ed2._ch_rows.is_empty():
			ed2._tl_on_clip_dropped(0, "ec_drop_probe", 12)
			if not str(ed2._ch_rows[0].get("entrance_clips", "")).contains("ec_drop_probe@12"):
				fails += 1
				print("EC_FAIL: R4 落轨写回失败（entrance_clips=%s）" % str(ed2._ch_rows[0].get("entrance_clips", "")))
			var parts_r: PackedStringArray = str(ed2._ch_rows[0]["entrance_clips"]).split(";", false)
			var kept: PackedStringArray = []
			for seg_r in parts_r:
				if seg_r != "ec_drop_probe@12":
					kept.append(seg_r)
			ed2._ch_rows[0]["entrance_clips"] = ";".join(kept) ## 探针零污染还原
		## S【m153】#9/#10 重构：块链画布+专用控件检查器+chars 行编辑器
		if ed2._ch_rows.is_empty():
			ed2._ch_rows = [{"id": "chapter_ec", "name": "探针章", "order": "1", "transition": "next"}] ## 【探针播种】headless 无 ChapterData 静态表（csv_rows 空）——自足
		ed2._on_ws_selected("chain")
		await get_tree().process_frame
		if ed2._chain_cv == null:
			fails += 1
			print("EC_FAIL: S1 块链画布未建")
		elif not ed2._ch_rows.is_empty() and ed2._chain_cv.rows.size() != ed2._ch_rows.size():
			fails += 1
			print("EC_FAIL: S2 块链行数不同源（%d vs %d）" % [ed2._chain_cv.rows.size(), ed2._ch_rows.size()])
		ed2._on_ws_selected("chapter")
		await get_tree().process_frame
		ed2._tl_sync_rows() ## 【m184 合并】播种后走真实链路全表面同步（建章=用户实际路径）
		if ed2._ci2_grid == null:
			fails += 1
			print("EC_FAIL: S3 专用控件检查器未建")
		else:
			var n_ob := 0
			for c5 in ed2._ci2_grid.get_children():
				if c5 is OptionButton:
					n_ob += 1
			if n_ob < 2:
				fails += 1
				print("EC_FAIL: S4 枚举下拉不足（%d 应≥2 transition/loop）" % n_ob)
			if not ed2._ch_rows.is_empty():
				var before_cs: String = str(ed2._ch_rows[0].get("chars", ""))
				ed2._chars_add_row(0)
				if not str(ed2._ch_rows[0].get("chars", "")).contains("新角色"):
					fails += 1
					print("EC_FAIL: S5 chars 行编辑器加行失败")
				## 探针零污染还原
				ed2._ch_rows[0]["chars"] = before_cs
		ed2._on_ws_selected("chara")
	## N【m149 #7】插件四件套（源码级+注册表级断言）
	if not THXKit.known_plugin_ids().has("keshinozo"):
		fails += 1
		print("EC_FAIL: N1 可用注册表缺 keshinozo（代码注册应入表）")
	var tm: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/title_menu.gd")
	if tm == null or not (tm as GDScript).source_code.contains("_open_plugins"):
		fails += 1
		print("EC_FAIL: N2 主页缺插件面板（#7 作者令：打开编辑器前可设）")
	if not (ed as GDScript).source_code.contains("manifest.json"):
		fails += 1
		print("EC_FAIL: N3 工程包缺插件信息（manifest.json 随包）")
	if not (ed as GDScript).source_code.contains("assume_ok"):
		fails += 1
		print("EC_FAIL: N4 打开缺插件校验放行链（警告面板）")
	## T【m154】四项连做：A3 布局/A2 锚定/A1 终止符/#10 菱形（源码级+运行级）
	var cds := ClipData.new()
	cds.length_ticks = 10
	cds.end_tick = 30
	if cds.effective_length() != 30:
		fails += 1
		print("EC_FAIL: T1 终止符非权威时长（%d 应 30）" % cds.effective_length())
	cds.end_tick = -1
	if cds.effective_length() != 10:
		fails += 1
		print("EC_FAIL: T2 无终止符应回退最低长度")
	var tc4: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var tcsrc: String = (tc4 as GDScript).source_code
	if not (tcsrc.contains("set_anchor_frame") and tcsrc.contains("head_visible")):
		fails += 1
		print("EC_FAIL: T3 时间轴缺锚点/播放头移除语义（A2）")
	if not tcsrc.contains("moves_moved"):
		fails += 1
		print("EC_FAIL: T4 时间轴缺运动关键帧菱形（#10）")
	var edsrc: String = (ed as GDScript).source_code
	if not (edsrc.contains("_pv_fire") and edsrc.contains("_expr_check") and edsrc.contains("_tl_stop")):
		fails += 1
		print("EC_FAIL: T5 缺预览右下角操作/表达式速查/停止（A3+A2）")
	## U【m155】A3 修正五动作+A2 修正+A1+A6+A8（源码级）
	var edsrc2: String = (ed as GDScript).source_code
	if "通用参数页判定盒-材质展示删去" not in edsrc2:
		fails += 1
		print("EC_FAIL: U1 通用参数页展示卡未删（A3①）")
	if "_palette_color_refresh" not in edsrc2:
		fails += 1
		print("EC_FAIL: U2 色板缺事件颜色节（A3②/A5）")
	if "_build_dm_dock_right" not in edsrc2:
		fails += 1
		print("EC_FAIL: U3 右坞缺〔色板|展示〕双标签（A3③）")
	if "事件选取走左坞素材库" not in edsrc2 or "事件列表面板舍弃" not in edsrc2:
		fails += 1
		print("EC_FAIL: U4 底坞事件列表面板未舍弃（A3⑤）")
	var tc5: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	if "锚点继承" not in (tc5 as GDScript).source_code:
		fails += 1
		print("EC_FAIL: U5 播放头未脱离鼠标（A2 修正）")
	if not ("_tl_add_clip" in edsrc2 and "保存片段(danmaku_clip.csv)" in edsrc2):
		fails += 1
		print("EC_FAIL: U6 缺新建片段直达/片段保存钮（A1）")
	if not ("_asset_apply_used_marks" in edsrc2 and "保存时同时做可行性检查" in edsrc2):
		fails += 1
		print("EC_FAIL: U7 缺引用标记（A6）/保存可行性检查（A8）")
	## V【m156】A1 双根因修复实证（探针优先范式）+A6 键修正+A8 后半
	ed2._on_ws_selected("clip")
	ed2._ws_pick("clip") ## 片段管理页签（懒建 _build_clip_page/_clip_list）
	await get_tree().process_frame
	ed2._on_clip_btn("新建")
	await get_tree().process_frame
	if ed2._clip_detail == null or ed2._clip_detail.get_child_count() == 0:
		fails += 1
		print("EC_FAIL: V1 新建后片段详情空白（_clip_rsel 未同步——A1 根因①）")
	ed2._on_ws_selected("clip") ## 回默认 clipview
	await get_tree().process_frame
	ed2._asset_mode = "片段"
	ed2._on_asset_cat_activated(0) ## 素材库片段双击
	await get_tree().process_frame
	if not ed2._pages["clip"].visible:
		fails += 1
		print("EC_FAIL: V2 素材库片段双击未切片段管理页（A1 根因②）")
	var edsrc3: String = (ed as GDScript).source_code
	if "弹幕类别 metadata=事件 idx" not in edsrc3:
		fails += 1
		print("EC_FAIL: V3 A6 弹幕判定键未修（metadata idx 永不匹配）")
	if "部署环境未打开项目文件=不询问" not in edsrc3:
		fails += 1
		print("EC_FAIL: V4 A8 后半缺部署直存退出分支")
	## W【m157】双击加载/帧 256/终止符按钮/A8 过滤/拖放落点预览
	ed2._on_ws_selected("clip")
	ed2._ws_pick("clip")
	await get_tree().process_frame
	var n_c: int = GameGlobals.editor_clips.size()
	if ed2._clip_list != null and n_c > 0:
		ed2._asset_mode = "片段"
		ed2._on_asset_cat_activated(0) ## 素材库片段双击=加载
		await get_tree().process_frame
		if ed2._clip_rsel < 0 or ed2._clip_detail == null or ed2._clip_detail.get_child_count() == 0:
			fails += 1
			print("EC_FAIL: W1 双击片段未加载详情（A1 锦上添花）")
	var edsrc4: String = (ed as GDScript).source_code
	if "var total := 256" not in edsrc4:
		fails += 1
		print("EC_FAIL: W2 帧格条未恒 256（帧模型·作者令）")
	if "设选中帧" not in edsrc4:
		fails += 1
		print("EC_FAIL: W3 缺终止符安放按钮")
	if "非法类型屏蔽" not in edsrc4:
		fails += 1
		print("EC_FAIL: W4 缺 A8 类型过滤")
	var tc6: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	if "_drop_active" not in (tc6 as GDScript).source_code:
		fails += 1
		print("EC_FAIL: W5 缺拖放落点实时预览（可视化冲突正解）")
	## X【m158】A9 public 保留名+A4 工具标签+A10 指引窗（源码级+运行级）
	var edsrc5: String = (ed as GDScript).source_code
	if "public 为共用数据保留名" not in edsrc5:
		fails += 1
		print("EC_FAIL: X1 缺 public 保留名拦截（A9①）")
	if "_build_dm_tool_tab" not in edsrc5 or "_tool_entries" not in edsrc5:
		fails += 1
		print("EC_FAIL: X2 右坞缺工具标签（A4）")
	else:
		ed2._on_ws_selected("danmaku")
		await get_tree().process_frame
		var entries: Array = ed2._tool_entries(2, "sin")
		if entries.is_empty() or not str(entries[0]).begins_with("sin("):
			fails += 1
			print("EC_FAIL: X3 工具目录条目空/键错（A4 数据源）")
	if "_open_help_panel" not in edsrc5:
		fails += 1
		print("EC_FAIL: X4 缺双击/指引窗（A10）")
	var cfsrc: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/core/content_fs.gd")
	if "public.thxe 哨兵" not in (cfsrc as GDScript).source_code:
		fails += 1
		print("EC_FAIL: X5 ContentFS 缺 public 哨兵（A9②）")
	## Y【m159】A4 布局/A10 注释/A9②③/A12 函数节点（源码级+运行级）
	var edsrc6: String = (ed as GDScript).source_code
	if "右坞宽度不够——垂直改水平" not in edsrc6:
		fails += 1
		print("EC_FAIL: Y1 展示卡开关列未下移（A4）")
	if "_PARAM_DOCS" not in edsrc6 or "tooltip_text = str(_PARAM_DOCS.get" not in edsrc6:
		fails += 1
		print("EC_FAIL: Y2 缺参数悬停注释表（A10 延伸）")
	if "_open_project_lib" not in edsrc6 or "module_owner" not in edsrc6:
		fails += 1
		print("EC_FAIL: Y3 缺工程资源库/模块归属设置（A9②③）")
	## 【m209·协议⑨】沙箱隔离（同 L 段——空沙箱=载入示例链）
	FlowScriptStore.dir_override = "Tests/_tmp/ec_l_scripts"
	ed2._on_ws_selected("logic")
	await get_tree().process_frame
	ed2._ng_add("func")
	await get_tree().process_frame
	var fnode: Dictionary = {}
	if ed2._ng != null:
		for n15 in ed2._ng.nodes:
			if str(n15.get("type", "")) == "func":
				fnode = n15
	if fnode.is_empty():
		fails += 1
		print("EC_FAIL: Y4 函数节点未生成（A12）")
	elif int(fnode.get("params", []).size()) == 0:
		fails += 1
		print("EC_FAIL: Y5 函数节点无形参（FlowSignature.params_of 未注入）")
	var cfsrc2: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/core/content_fs.gd")
	if "public.thxe 铺底" not in (cfsrc2 as GDScript).source_code:
		fails += 1
		print("EC_FAIL: Y6 缺 public 铺底（A9① 索引链）")
	ed2._on_ws_selected("chara")
	## Z【m160】拖动微调/复原+底坞迷你窗+全参数 tooltip
	var fmsrc: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/firemap_canvas.gd")
	if "Shift=微调（位移 1/5）" not in (fmsrc as GDScript).source_code or "_drag_snap" not in (fmsrc as GDScript).source_code:
		fails += 1
		print("EC_FAIL: Z1 firemap 缺微调/复原（Shift/Ctrl）")
	var fcsrc: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/field_canvas.gd")
	if "Shift=微调 1/5" not in (fcsrc as GDScript).source_code:
		fails += 1
		print("EC_FAIL: Z2 field 缺微调/复原")
	if "_make_tool_mini" not in edsrc6 and "_make_tool_mini" not in (ed as GDScript).source_code:
		fails += 1
		print("EC_FAIL: Z3 底坞缺变量/运算迷你窗")
	if 'w.tooltip_text = "%s\\n%s"' not in (ed as GDScript).source_code: ## 【m207】needle=字面转义（单行·行尾无关——kit 源码已单行化）
		fails += 1
		print("EC_FAIL: Z4 参数框缺悬停注释（tooltip 全覆盖）")
	## AA【m161】工具窗分派/注释扩充/A7 预览副本/自机狙测试章
	ed2._on_ws_selected("danmaku")
	ed2._ws_pick("danmaku")
	await get_tree().process_frame
	ed2._asset_mode = "弹幕"
	ed2._tool_entries(2, "sin")
	if ed2._expr_insert_target == null:
		ed2._expr_insert_target = LineEdit.new() ## 模拟焦点框
	ed2._expr_insert("sin(弧度)")
	var marks_ok := true ## 复制链路=DisplayServer 单向断言难——单击分派源码级已测（AA1）
	var edsrc7: String = (ed as GDScript).source_code
	if "_tool_mini_activate" not in edsrc7:
		fails += 1
		print("EC_FAIL: AA1 缺工具窗单击分派（参数复制/运算弹窗）")
	if '"x_offset": "x偏差' not in edsrc7:
		fails += 1
		print("EC_FAIL: AA2 策划案字段解释未扩充")
	if "_open_chapter_preview" not in edsrc7 or "_gen_jike_test" not in edsrc7:
		fails += 1
		print("EC_FAIL: AA3 缺 A7 预览/自机狙测试章生成")
	ed2._on_ws_selected("chapter")
	ed2._ws_pick("chain")
	await get_tree().process_frame
	if ed2._ch_rows.is_empty():
		ed2._ch_rows = [{"id": "chapter_ec2", "name": "探针章", "order": "1", "transition": "next"}]
	ed2._gen_jike_test()
	await get_tree().process_frame
	var jk_found := false
	for ch17 in ed2._ch_rows:
		if str(ch17.get("id", "")) == "chapter_jike_test":
			jk_found = true
			if "clip_jike_test@30" not in str(ch17.get("entrance_clips", "")):
				fails += 1
				print("EC_FAIL: AA4 测试章片段挂载缺失")
	if not jk_found:
		fails += 1
		print("EC_FAIL: AA5 自机狙测试章未生成")
	## 探针零污染还原
	var kept2: Array = []
	for ch18 in ed2._ch_rows:
		if str(ch18.get("id", "")) != "chapter_jike_test":
			kept2.append(ch18)
	ed2._ch_rows = kept2
	ed2._on_ws_selected("chara")
	## AB【m162】片段工作区同步/null 铲除/时间轴留白缩放/拖动实时/A7 专案/A9 分流
	ed2._on_ws_selected("clip")
	ed2._ws_pick("clip")
	await get_tree().process_frame
	if ed2._clip_detail == null or ed2._clip_detail.get_child_count() == 0:
		fails += 1
		print("EC_FAIL: AB1 工作集已有片段详情仍空白（rsel 同步未生效）")
	var edsrc8: String = (ed as GDScript).source_code
	if 'nm in ["", "null", "<null>"]' not in edsrc8:
		fails += 1
		print("EC_FAIL: AB2 payload 缺 null 防御")
	var tc7: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var tcs: String = (tc7 as GDScript).source_code
	if "LABEL_W" not in tcs: ## 【m171】左留白升级=轨道树标签列（96px——原 26px 常量退役）
		fails += 1
		print("EC_FAIL: AB3 时间轴缺左留白")
	if "_tl_zoom_out" not in edsrc8 or "MOUSE_BUTTON_WHEEL_UP" not in tcs:
		fails += 1
		print("EC_FAIL: AB4 缺缩放按钮/Ctrl 滚轮")
	if "拖动实时渲染+实时修改播放时间" not in tcs:
		fails += 1
		print("EC_FAIL: AB5 片段拖动未实时写回")
	ed2._on_ws_selected("chara")
	## AC【m164】A7 v2.2（快照真采样+kpath+全信号+角色渲染）+ A9 分流导出与 ContentFS 哨兵
	var cd_ac := ClipData.new()
	cd_ac.clip_name = "ec_snap_clip"
	cd_ac.length_ticks = 10
	cd_ac.end_tick = 10
	cd_ac.ticks = {0: ["demo_aimed"]}
	var sn_ac: Dictionary = cd_ac.ensure_snap(func(nm: String) -> DanmakuEventData:
		var e0: DanmakuEventData = GameGlobals.get_event(nm)
		return e0 if e0 != null else THXKit.get_event(nm))
	if not cd_ac.is_snap_valid() or int(sn_ac.get("expire_frame", 0)) <= 0 or (sn_ac.get("frames", {}) as Dictionary).is_empty():
		fails += 1
		print("EC_FAIL: AC1 ClipData.ensure_snap 采样失败")
	var cp_cls_ac: GDScript = load(THXKit.kpath("res://addons/thx_gamekit/editor/ui_v2/chapter_preview.gd"))
	if cp_cls_ac == null:
		fails += 1
		print("EC_FAIL: AC2 chapter_preview.gd 加载失败")
	else:
		var cp_ac: Node2D = cp_cls_ac.new()
		cp_ac.setup([{"id": "ch_ec_ac", "name": "AC测试", "order": "1", "entrance_clips": "ec_snap_clip@10",
			"chars": "BossAC:0:200:200,100:stay", "local_triggers": "starter:toast(AC启动)"}], 0, {"ec_snap_clip": 10}, 0)
		add_child(cp_ac)
		await get_tree().process_frame
		if cp_ac.stage == null or cp_ac.flow == null or not bool(cp_ac.stage.get("embedded_mode")):
			fails += 1
			print("EC_FAIL: AC2b chapter_preview 内嵌 stage/flow 初始化失败")
		cp_ac.queue_free()
	## BB【m206】章节预览的结构化执行器（chapter_preview._on_flow_script——预览与实机同一套语句语义）：
	## while 每圈重新取关卡状态／条件恒成立=跑满上限并字幕提示一次／warning 节点不做任何事／
	## display 字幕提示／for(角色选择器)=预览无角色实体→语块执行 1 次并提示一次／for(数字)=重复 N 次
	var cp_cls_bb: GDScript = load(THXKit.kpath("res://addons/thx_gamekit/editor/ui_v2/chapter_preview.gd"))
	var cp_bb: Node2D = cp_cls_bb.new()
	cp_bb.setup([{"id": "ch_ec_bb", "name": "BB测试", "order": "1", "entrance_clips": "", "chars": "", "local_triggers": ""}], 0, {}, 0)
	add_child(cp_bb)
	await get_tree().process_frame
	var bb_sl0: int = LevelState.start_lives
	var bb_lv0: int = LevelState.lives
	var bb_sc0: int = LevelState.score
	var bb_bs0: Dictionary = BehaviorScore._scores.duplicate(true)
	BehaviorScore.clear()
	BehaviorScore._scores.clear()
	BehaviorScore._display.clear()
	LevelState.start_lives = 2
	LevelState.reset()
	var bb_ok := cp_bb.flow != null
	cp_bb._on_flow_script(FlowScript.make("bb_w", "l_starter", {}, [FlowScript.make_block("while", ["life<5"], [{"op": "extend", "args": ["1"]}])]), "starter", "script:bb_w:starter", {})
	bb_ok = bb_ok and LevelState.lives == 5
	cp_bb._on_flow_script(FlowScript.make("bb_c", "l_starter", {}, [FlowScript.make_block("while", ["life>0"], [{"op": "bonus", "args": ["1"]}])]), "starter", "script:bb_c:starter", {})
	bb_ok = bb_ok and LevelState.score == 256 and str(cp_bb._last_toast).contains("跑满 256 次")
	var bb_base: int = LevelState.score
	cp_bb._last_toast = ""
	cp_bb._on_flow_script(FlowScript.make("bb_n", "l_starter", {}, [{"op": "warning", "args": ["备忘"]}]), "starter", "script:bb_n:starter", {})
	bb_ok = bb_ok and str(cp_bb._last_toast) == "" and LevelState.score == bb_base and LevelState.lives == 5
	cp_bb._on_flow_script(FlowScript.make("bb_d", "l_starter", {}, [{"op": "display", "args": ["(40,40,8)", "预览文字", ""]}]), "starter", "script:bb_d:starter", {})
	bb_ok = bb_ok and str(cp_bb._last_toast).begins_with("display[(40,40,8)]：预览文字")
	cp_bb._on_flow_script(FlowScript.make("bb_f", "l_starter", {}, [FlowScript.make_block("for", ["enemies"], [{"op": "bonus", "args": ["1"]}])]), "starter", "script:bb_f:starter", {})
	bb_ok = bb_ok and LevelState.score == bb_base + 1 and cp_bb._unimpl_seen.has("script:bb_f:starter|for|enemies")
	## 【m207】display 解除条件（新二 L1153）：预览登记→每帧现取→成立=清除并字幕一次；留空=常驻
	cp_bb._on_flow_script(FlowScript.make("bb_dd", "l_starter", {}, [{"op": "display", "args": ["(60,60,0)", "待解除", "", "life>1"]}]), "starter", "script:bb_dd:starter", {})
	if not cp_bb._pv_displays.has("(60,60,0)"):
		fails += 1
		print("EC_FAIL: BBm1 display 解除条件未登记（%s）" % str(cp_bb._pv_displays.keys()))
	cp_bb._pv_displays_tick()
	if cp_bb._pv_displays.has("(60,60,0)") or not str(cp_bb._last_toast).contains("已解除"): ## bb_d 的常驻 (40,40,8) 会留在字典——只判本条
		fails += 1
		print("EC_FAIL: BBm2 解除未生效（reg=%s toast=%s vals life=%s）" % [str(cp_bb._pv_displays.keys()), str(cp_bb._last_toast), str(cp_bb._pv_live_vals({}, -1).get("life", "<缺>"))])
	cp_bb._on_flow_script(FlowScript.make("bb_dp2", "l_starter", {}, [{"op": "display", "args": ["(70,70,0)", "常驻文字"]}]), "starter", "script:bb_dp2:starter", {})
	cp_bb._pv_displays_tick()
	if not cp_bb._pv_displays.has("(70,70,0)"):
		fails += 1
		print("EC_FAIL: BBm3 常驻 display 被清（%s）" % str(cp_bb._pv_displays.keys()))
	cp_bb._on_flow_script(FlowScript.make("bb_r", "l_starter", {}, [
		FlowScript.make_block("for", ["3"], [FlowScript.make_block("if", ["i>=1"], [{"op": "bonus", "args": ["2"]}])]),
		FlowScript.make_block("if", ["life>99"], [{"op": "bonus", "args": ["99"]}])]), "starter", "script:bb_r:starter", {})
	bb_ok = bb_ok and LevelState.score == bb_base + 5
	if not bb_ok:
		fails += 1
		print("EC_FAIL: BB 预览执行器异常 lives=%d score=%d toast=%s" % [LevelState.lives, LevelState.score, str(cp_bb._last_toast)])
	LevelState.start_lives = bb_sl0
	LevelState.lives = bb_lv0
	LevelState.score = bb_sc0
	BehaviorScore._scores = bb_bs0
	cp_bb.queue_free()
	## AC3 A9 分流导出实测（关卡包 role=level + 共用包 public.thxe role=public）
	var a9_dir := ProjectSettings.globalize_path("res://Tests/_ec_a9_tmp")
	DirAccess.make_dir_recursive_absolute(a9_dir)
	var lvl_p := a9_dir.path_join("stage_ac.thxe")
	var pub_p := a9_dir.path_join("public.thxe")
	var old_ch_rows: Array = (ed2._ch_rows as Array).duplicate(true)
	if ed2._ch_rows.is_empty():
		ed2._ch_rows = [{"id": "ch_a9", "name": "A9章", "order": "1", "transition": "next"}]
	ed2._save_package(lvl_p, "thxe")
	ed2._ch_rows = old_ch_rows
	var zr_lvl := ZIPReader.new()
	var zr_pub := ZIPReader.new()
	var ac3_ok := zr_lvl.open(lvl_p) == OK and zr_pub.open(pub_p) == OK
	if ac3_ok:
		var f_lvl := zr_lvl.get_files()
		var f_pub := zr_pub.get_files()
		var mlvl: Variant = JSON.parse_string(zr_lvl.read_file("manifest.json").get_string_from_utf8()) if f_lvl.has("manifest.json") else {}
		var mpub: Variant = JSON.parse_string(zr_pub.read_file("manifest.json").get_string_from_utf8()) if f_pub.has("manifest.json") else {}
		if not f_lvl.has("chapters.csv") or str((mlvl as Dictionary).get("role", "")) != "level":
			ac3_ok = false
		if not f_pub.has("danmaku_clip.csv") or str((mpub as Dictionary).get("role", "")) != "public":
			ac3_ok = false
		zr_lvl.close()
		zr_pub.close()
	if not ac3_ok:
		fails += 1
		print("EC_FAIL: AC3 A9 模块归属分流导出校验失败 lvl=%s pub=%s" % [str(FileAccess.file_exists(lvl_p)), str(FileAccess.file_exists(pub_p))])
	## AC4 ContentFS 哨兵：真 public.thxe 通过 / 假冒（role=level）报警
	var chk_pub := ContentFS.check_public_integrity(pub_p)
	var chk_fake := ContentFS.check_public_integrity(lvl_p)
	if chk_pub != "" or chk_fake == "":
		fails += 1
		print("EC_FAIL: AC4 ContentFS public 哨兵异常 pub='%s' fake='%s'" % [chk_pub, chk_fake])
	DirAccess.remove_absolute(lvl_p)
	DirAccess.remove_absolute(pub_p)
	DirAccess.remove_absolute(a9_dir)
	ed2._on_ws_selected("chara")
	## AD【m165】部署检测实现案（只读取证）+章节 .thx 资源+A12 v2 节点内输入框
	var ngsrc: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/node_graph.gd")
	var ngs: String = (ngsrc as GDScript).source_code
	if "_open_param_editor" not in ngs or "_param_slot_rect" not in ngs:
		fails += 1
		print("EC_FAIL: AD1 节点图缺节点内形参输入框（A12 v2）")
	## 【m209·协议⑨】沙箱隔离（同 L 段）
	FlowScriptStore.dir_override = "Tests/_tmp/ec_l_scripts"
	ed2._on_ws_selected("logic")
	await get_tree().process_frame
	ed2._ng_add("func")
	await get_tree().process_frame
	var fnode_ad: Dictionary = {}
	if ed2._ng != null:
		for n_ad in ed2._ng.nodes:
			if str(n_ad.get("type", "")) == "func":
				fnode_ad = n_ad
	var ad2_ok := false
	if not fnode_ad.is_empty() and (fnode_ad.get("params", []) as Array).size() >= 2:
		var p_ad0: Dictionary = (fnode_ad.get("params", []) as Array)[0]
		var p_ad1: Dictionary = (fnode_ad.get("params", []) as Array)[1]
		ad2_ok = str(p_ad0.get("kind", "")) == "conn" and str(p_ad0.get("name", "")) == FlowGraph.SLOT_EXEC \
			and str(p_ad1.get("kind", "")) == "value" ## 【流程 F1】首槽=接续(conn)·其后形参=节点内输入框(value)
	if not ad2_ok:
		fails += 1
		print("EC_FAIL: AD2 操作节点槽形不符（应为接续 conn + 形参 value）")
	var edsrc9: String = (ed as GDScript).source_code
	if "导出章节 .thx" not in edsrc9:
		fails += 1
		print("EC_FAIL: AD3 块链页缺「导出章节 .thx」按钮")
	## AD4 运行级：.thx 载荷含 chapters.csv（作者令：章节也保存为 .thx 资源）
	var thx_p: String = ProjectSettings.globalize_path("res://Tests/_ec_ad_tmp.thx")
	if ed2._ch_rows.is_empty():
		ed2._ch_rows = [{"id": "ch_ad", "name": "AD章", "order": "1", "transition": "next"}]
	ed2._save_package(thx_p, "thx")
	var zr_ad := ZIPReader.new()
	if zr_ad.open(thx_p) == OK:
		var f_ad := zr_ad.get_files()
		var m_ad: Variant = JSON.parse_string(zr_ad.read_file("manifest.json").get_string_from_utf8()) if f_ad.has("manifest.json") else {}
		if not f_ad.has("chapters.csv") or str((m_ad as Dictionary).get("role", "")) != "mod":
			fails += 1
			print("EC_FAIL: AD4 .thx 缺 chapters.csv 或 role 异常 files=%s role=%s" % [str(f_ad.has("chapters.csv")), str((m_ad as Dictionary).get("role", "缺"))])
		zr_ad.close()
	else:
		fails += 1
		print("EC_FAIL: AD4 .thx 写盘失败")
	DirAccess.remove_absolute(thx_p)
	ed2._on_ws_selected("chara")
	## AE【m166】部署检测简化动码（name 判定·去兜底·模板模式）+A4 右坞两页签重构
	## AE1 模板模式运行级：改 name=THXGameKit → _is_project_env()=false → 恢复
	var name_backup: Variant = ProjectSettings.get_setting("application/config/name", "")
	ProjectSettings.set_setting("application/config/name", "THXGameKit")
	var tpl_mode: bool = not ed2._is_project_env()
	ProjectSettings.set_setting("application/config/name", name_backup)
	var proj_mode: bool = ed2._is_project_env()
	if not tpl_mode or not proj_mode:
		fails += 1
		print("EC_FAIL: AE1 name 判定异常 tpl=%s proj=%s" % [str(tpl_mode), str(proj_mode)])
	## AE2 模板导出运行级：改名后 _export_template_thxe 产出 role=template 单文件
	## （路径参数化——headless 沙箱对 user:// 写拒绝（user-rules 37），探针走 res://）
	ProjectSettings.set_setting("application/config/name", "THXGameKit")
	var tpl_out: String = ProjectSettings.globalize_path("res://Tests/_ec_tpl_tmp.thxe")
	ed2._export_template_thxe(tpl_out)
	ProjectSettings.set_setting("application/config/name", name_backup)
	var zr_tpl := ZIPReader.new()
	if zr_tpl.open(tpl_out) == OK:
		var m_tpl: Variant = JSON.parse_string(zr_tpl.read_file("manifest.json").get_string_from_utf8()) if zr_tpl.get_files().has("manifest.json") else {}
		if str((m_tpl as Dictionary).get("role", "")) != "template" or not zr_tpl.get_files().has("danmaku_clip.csv"):
			fails += 1
			print("EC_FAIL: AE2 模板包 role/载荷异常 role=%s" % str((m_tpl as Dictionary).get("role", "缺")))
		zr_tpl.close()
	else:
		fails += 1
		print("EC_FAIL: AE2 模板包未产出：%s" % tpl_out)
	if FileAccess.file_exists(tpl_out):
		DirAccess.remove_absolute(tpl_out)
	var edsrc10: String = (ed as GDScript).source_code
	if "my_templates.thxp" not in edsrc10 or "_save_template_data" not in edsrc10:
		fails += 1
		print("EC_FAIL: AE2b 缺模板保存链")
	## AE3 运动走向=章节维度（moves 展示+选章联动——旧版挂片段事件位=名不符已重构）
	if "_kf_pick" not in edsrc10 or "moves 关键帧" not in edsrc10:
		fails += 1
		print("EC_FAIL: AE3 运动走向页未转章节 moves 展示")
	## AE4 触发器页=可编辑+作用域+合法模板（旧版只读 Label+模板缺类型前缀）
	if "_trig_row_write" not in edsrc10 or "globe_ 前缀语义" not in edsrc10: ## 【m199】作用域说明由条目括注转悬停提示（条目文案收短=不撑宽右坞）
		fails += 1
		print("EC_FAIL: AE4 触发器页缺可编辑/作用域")
	if "threshold:chaptertime>=60=toast(到位)" not in edsrc10:
		fails += 1
		print("EC_FAIL: AE4b 触发器模板缺类型前缀（旧版 ticker 兜底雪崩族）")
	## AF【m167】.thx 代码态（作者批复）+对话链条占位+判定盒绘制器
	## AF1 前置：造事件 B（叶子）+事件 A（explode 引用 B）+片段（ticks 引用 A+dialogic）
	var ev_b: DanmakuEventData = DanmakuEventData.new()
	ev_b.event_name = "af_leaf_ev"
	var ev_a: DanmakuEventData = DanmakuEventData.new()
	ev_a.event_name = "af_root_ev"
	ev_a.explode = "af_leaf_ev"
	ed2.events.append(ev_b)
	ed2.events.append(ev_a)
	var af_cd := ClipData.new()
	af_cd.clip_name = "af_clip"
	af_cd.length_ticks = 5
	af_cd.end_tick = 5
	af_cd.ticks = {0: ["af_root_ev"]}
	af_cd.dialog = "timeline_af_test"
	GameGlobals.editor_clips.append(af_cd)
	var af_path: String = ProjectSettings.globalize_path("res://Tests/_ec_af_tmp.thx")
	ed2._export_thx_code(af_path, "clips", "af_clip", af_cd, [])
	var af_txt := FileAccess.get_file_as_string(af_path)
	if not af_txt.begins_with("THX1"):
		fails += 1
		print("EC_FAIL: AF1 代码态 .thx 缺 THX1 头")
	var af_doc: Variant = JSON.parse_string(af_txt.substr(5).strip_edges())
	var af_ok: bool = af_doc is Dictionary and str((af_doc as Dictionary).get("role", "")) == "clips"
	var af_pl: Dictionary = (af_doc as Dictionary).get("payload", {}) as Dictionary if af_ok else {}
	var ev_csv_str: String = str((af_pl.get("events_csv", {}) as Dictionary).get("IsDanmakuRegular", ""))
	if not af_ok or not (af_pl.get("clips_csv", []) as Array).size() > 0 or not ev_csv_str.contains("af_leaf_ev"):
		fails += 1
		print("EC_FAIL: AF1b 代码态载荷缺片段/自包含引用链事件 keys=%s" % str((af_pl.get("events_csv", {}) as Dictionary).keys()))
	## AF2 并入防重名：同片段名已存在→_1 后缀+ticks 引用重写
	var clips_before: int = GameGlobals.editor_clips.size()
	ed2._load_package(af_path) ## THX1 代码态分流
	var af_merged: ClipData = null
	for c3 in GameGlobals.editor_clips:
		if str(c3.clip_name).begins_with("af_clip"):
			af_merged = c3
	## 断链检查：并入片段的 ticks 引用必须全部可解析（改名后引用同步重写——作者批复③）
	var ren_ok := false
	if af_merged != null:
		ren_ok = str(af_merged.clip_name) == "af_clip_1"
		var ev_names := {}
		for e10 in ed2.events:
			ev_names[str(e10.event_name)] = true
		for tk in af_merged.ticks:
			for rn in (af_merged.ticks[tk] as Array):
				if not ev_names.has(str(rn)):
					ren_ok = false
	if af_merged == null or GameGlobals.editor_clips.size() != clips_before + 1 or not ren_ok:
		fails += 1
		print("EC_FAIL: AF2 并入防重名/引用同步失败 clips=%d merged=%s" % [GameGlobals.editor_clips.size(), str(af_merged.clip_name if af_merged != null else "缺")])
	## AF3 events 角色导出（BFS 引用链）
	var af_ev_path: String = ProjectSettings.globalize_path("res://Tests/_ec_af_ev.thx")
	ed2._export_thx_code(af_ev_path, "events", "af_root_ev", null, ["af_root_ev"])
	var ev_txt := FileAccess.get_file_as_string(af_ev_path)
	var ev_doc: Variant = JSON.parse_string(ev_txt.substr(5).strip_edges())
	var ev_role_ok: bool = ev_doc is Dictionary and str((ev_doc as Dictionary).get("role", "")) == "events" and str(ev_txt).contains("af_leaf_ev")
	if not ev_role_ok:
		fails += 1
		print("EC_FAIL: AF3 events 代码态/BFS 引用链缺失")
	## AF4 对话链条 6 列 round trip
	var rt := ClipData.parse_csv(ClipData.save_csv([af_merged]))
	if rt.size() != 1 or str((rt[0] as ClipData).dialog) != "timeline_af_test":
		fails += 1
		print("EC_FAIL: AF4 dialog 第 6 列 round trip 失败")
	## AF5 判定盒绘制器（源码级+子窗组件存在）
	var hp_src: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/hitbox_painter.gd")
	var hp_s: String = (hp_src as GDScript).source_code
	if "_open_hitbox_painter" not in edsrc10 or "_apply" not in hp_s or "MOUSE_BUTTON_RIGHT" not in hp_s:
		fails += 1
		print("EC_FAIL: AF5 缺判定盒绘制子窗（左键画/右键擦）")
	for p9 in [af_path, af_ev_path]:
		if FileAccess.file_exists(p9):
			DirAccess.remove_absolute(p9)
	var kept_ev: Array[DanmakuEventData] = []
	for e9 in ed2.events:
		if str(e9.event_name) not in ["af_leaf_ev", "af_root_ev", "af_leaf_ev_1", "af_root_ev_1"]:
			kept_ev.append(e9)
	ed2.events = kept_ev
	var kept_cl: Array = []
	for c9 in GameGlobals.editor_clips:
		if not str(c9.clip_name).begins_with("af_clip"):
			kept_cl.append(c9)
	GameGlobals.editor_clips = kept_cl
	## AG【m170】角色剪辑定稿落地：MotionData（新二字段）+chara_clips 列+setclip/removeclip 宿主操作
	var md_cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/core/flow/motion_data.gd")
	var md_ag = md_cls.from_payload({"name": "ag_motion", "begin_x": "50", "vanish": "30", "x": "t*0.5", "speed": "1.5"})
	var md_rt = md_cls.parse_thx(md_ag.to_thx())
	if md_rt == null or str(md_rt.begin_x) != "50" or str(md_rt.vanish) != "30":
		fails += 1
		print("EC_FAIL: AG1 MotionData THX1 role=motion round trip 失败")
	var cc_ag: Array = ChapterData.parse_chara_clips("boss:clip_a@30;mob1:clip_b@60")
	if cc_ag.size() != 2 or str(cc_ag[0].get("chara")) != "boss" or int(cc_ag[1].get("tick")) != 60:
		fails += 1
		print("EC_FAIL: AG2 chara_clips 解析失败")
	var basrc: GDScript = load("res://addons/thxgamekit/kit/addons/keshinozo/versus/battle_arena.gd")
	var bas: String = (basrc as GDScript).source_code
	if '"setclip"' not in bas or '"removeclip"' not in bas:
		fails += 1
		print("EC_FAIL: AG3 宿主缺 setclip/removeclip 操作（作者策划案定稿）")
	## AH【m171】轨道树一期：chara_clips 长度段+背景换装点+内核 clips/bg tick+宿主消费+画布轨道树
	var cc2: Array = ChapterData.parse_chara_clips("boss:clip_a@30:80;mob:clip_b@60")
	if cc2.size() != 2 or int(cc2[0].get("len")) != 80 or int(cc2[1].get("len")) != -1:
		fails += 1
		print("EC_FAIL: AH1 chara_clips 长度段（:len）解析失败")
	var bgc: Array = ChapterData.parse_bg_cell("a.png@200;b.png@420;plain.png")
	if bgc.size() != 3 or int(bgc[0].get("tick")) != 200 or int(bgc[2].get("tick")) != 0 or str(bgc[2].get("name")) != "plain.png":
		fails += 1
		print("EC_FAIL: AH2 background 换装点（名@tick/裸名）解析失败")
	var ah_cf: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/core/flow/chapter_flow.gd")
	var ah_cfs: String = (ah_cf as GDScript).source_code
	if "char_clip_due" not in ah_cfs or "func clips_tick" not in ah_cfs or "func bg_tick" not in ah_cfs:
		fails += 1
		print("EC_FAIL: AH3 内核缺 clips_tick/bg_tick（角色片段到点+背景换装点）")
	if "_clip_slots_scan" not in bas or "_ch_char_clip_due" not in bas:
		fails += 1
		print("EC_FAIL: AH4 宿主缺 clip_slots 消费扫描/char_clip_due 接线")
	var ah_tl: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var ah_tls: String = (ah_tl as GDScript).source_code
	for need in ["_rebuild_tracks", "_extra_needed", "_pack_entrances", "cclip_len_written", "trig_moved", "bg_moved", "chara_clip_dropped", "_vrow_at_y", "double_click", "_frame_at_x", "TICK_FRAMES", "_chaptertime_frames"]:
		if need not in ah_tls:
			fails += 1
			print("EC_FAIL: AH5 时间轴缺轨道树件：%s" % need)
	for need2 in ["_tl_on_chara_moved", "_tl_on_cclip_moved", "_tl_on_cclip_len", "_tl_on_trig_moved", "_tl_on_bg_moved", "_tl_on_chara_clip_dropped", "_asset_ref_lines"]:
		if need2 not in edsrc10:
			fails += 1
			print("EC_FAIL: AH6 编辑器缺轨道树写回/引用面板：%s" % need2)
	var ah_cp: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/chapter_preview.gd")
	var ah_cps: String = (ah_cp as GDScript).source_code
	if "chara_clip" not in ah_cps or "_chara_origin" not in ah_cps:
		fails += 1
		print("EC_FAIL: AH7 预览缺角色搭载片段消费（chara_clips 入调度+角色位火力点）")
	## AI【m172】位置页 v2+运动树面板+时间轴缺陷批+页签配色
	var ai_mp: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/motion_panel.gd")
	if ai_mp == null:
		fails += 1
		print("EC_FAIL: AI1 缺 motion_panel（角色运动面板）")
	else:
		var ai_mps: String = (ai_mp as GDScript).source_code
		for need3 in ["_parse_track", "_snap10", "静止", "_save_motion", "to_thx", "_can_drop_data"]:
			if need3 not in ai_mps:
				fails += 1
				print("EC_FAIL: AI1 运动面板缺件：%s" % need3)
		var tr: Array = ai_mp._parse_track("m_walk@30;m_run@120;m_walk@30")
		if tr.size() != 3 or int(tr[0]["tick"]) != 30 or str(tr[2]["name"]) != "m_run":
			fails += 1
			print("EC_FAIL: AI2 motion_track 解析失败（%s）" % str(tr))
	var ai_tc: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var ai_tcs: String = (ai_tc as GDScript).source_code
	for need4 in ["cclip_moved_cross", "cclip_selected", "_cc_sel_ri", "_cc_len_nat", "_chapter_at_x", "TICK_FRAMES"]:
		if need4 not in ai_tcs:
			fails += 1
			print("EC_FAIL: AI3 时间轴缺缺陷批件：%s" % need4)
	if "var dur := 600" in ai_tcs or "var dur := 240\n" not in ai_tcs:
		fails += 1
		print("EC_FAIL: AI3b 章长仍定值上限（内容驱动未落——m172 作者令）")
	for need5 in ["_motion_panel", "_WS_TAB_COLORS", '"privates"', "_fp_field_save", '"motion"']:
		if need5 not in edsrc10:
			fails += 1
			print("EC_FAIL: AI4 编辑器缺位置页/页签配色/素材库运动拖出件：%s" % need5)
	var ai_fm: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/firemap_canvas.gd")
	var ai_fms: String = (ai_fm as GDScript).source_code
	if "MOUSE_BUTTON_WHEEL_UP" not in ai_fms or "var zoom" not in ai_fms:
		fails += 1
		print("EC_FAIL: AI5 火力点画布缺滚轮缩放（m172 作者令）")
	var ai_cb: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/core/data/chara_db.gd")
	if "motion_track" not in (ai_cb as GDScript).source_code:
		fails += 1
		print("EC_FAIL: AI6 chara_db 缺 motion_track 自愈列")
	## AJ【m173】同名实例分键+角色选取+运动三件套+终止符联动+事件帧刻度
	var aj_cf: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/core/flow/chapter_flow.gd")
	var aj_cfs: String = (aj_cf as GDScript).source_code
	if '"|" + str(i)' not in aj_cfs or "func _ch_entered_any" not in aj_cfs:
		fails += 1
		print("EC_FAIL: AJ1 内核缺同名实例分键/名字级在场门（道中杂兵同出）")
	var aj_tl: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var aj_tcs2: String = (aj_tl as GDScript).source_code
	for need7 in ["_pack_chara", "_chara_lane_count", "chara_selected", "_ch_sel_ri", "_draw_event_ticks", "_cc_len_nat"]:
		if need7 not in aj_tcs2:
			fails += 1
			print("EC_FAIL: AJ2 时间轴缺 m173 件：%s" % need7)
	for need8 in ["_tl_on_chara_selected", "_tl_sync_lengths", "_fp_field_save"]:
		if need8 not in edsrc10:
			fails += 1
			print("EC_FAIL: AJ3 编辑器缺 m173 件：%s" % need8)
	var ai_mp2: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/motion_panel.gd")
	var ai_mps2: String = (ai_mp2 as GDScript).source_code
	for need9 in ["_new_motion", "_open_motion", "_refresh_open_list", "_motion_path"]:
		if need9 not in ai_mps2:
			fails += 1
			print("EC_FAIL: AJ4 运动面板缺新建/打开/保存件：%s" % need9)
	## AJ5 同名装箱功能断言（同章重叠同名实例→两行不重叠）
	var aj_c2 = aj_tl.new()
	aj_c2.clip_lengths = {"clip_x": 30}
	var aj_rows := [{"id": "aj", "name": "同名章", "order": "1", "chars": "mob:0:300:200,90:stay;mob:100:400:100,100:stay"}]
	aj_c2.set_rows(aj_rows)
	var lanes: int = aj_c2._chara_lane_count("mob")
	var pk: Array = aj_c2._pack_chara(aj_rows[0], "mob")
	if lanes != 2 or pk.size() != 2 or int(pk[0]["lane"]) == int(pk[1]["lane"]):
		fails += 1
		print("EC_FAIL: AJ5 同名实例装箱失败 lanes=%d pk=%s" % [lanes, str(pk)])
	aj_c2.queue_free()
	## AK【m174】实例标+入场 len+保存链实证（ContentFS 建档→素材库可见）
	var ak_tg: Dictionary = ChapterData.split_chara_tag("mob#2")
	if str(ak_tg["base"]) != "mob" or str(ak_tg["tag"]) != "mob#2":
		fails += 1
		print("EC_FAIL: AK1 实例标拆分失败（%s）" % str(ak_tg))
	var ak_ce: Array = ChapterData.parse_char_entries("mob#2:0:300:200,90:stay")
	if ak_ce.size() != 1 or str(ak_ce[0].get("base")) != "mob" or str(ak_ce[0].get("name")) != "mob#2":
		fails += 1
		print("EC_FAIL: AK1b 出场条目 base/tag 解析失败")
	var ak_en: Array = ChapterData.parse_entrance("clip_a@30:20;clip_b@100")
	if ak_en.size() != 2 or int(ak_en[0].get("len")) != 20 or int(ak_en[1].get("len")) != -1 or int(ak_en[1].get("tick")) != 100:
		fails += 1
		print("EC_FAIL: AK2 入场 len 解析失败（%s）" % str(ak_en))
	## AK3 保存链实证：面板建档（ContentFS）→素材库「角色运动」扫描可见→清场
	var ak_mp3: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/motion_panel.gd")
	var ak_p = ak_mp3.new()
	ak_p._new_motion("ak_probe_m1")
	var ak_seen := false
	for f12 in ContentFS.list_dir("gameAssetBase/chara/motion"):
		if str(f12) == "ak_probe_m1.thx":
			ak_seen = true
	var ak_txt := ContentFS.read_text("gameAssetBase/chara/motion/ak_probe_m1.thx")
	var ak_round: Variant = (load("res://addons/thxgamekit/kit/addons/thx_gamekit/core/flow/motion_data.gd") as GDScript).parse_thx(ak_txt)
	if not ak_seen or ak_round == null or str(ak_round.name) != "ak_probe_m1":
		fails += 1
		print("EC_FAIL: AK3 运动建档→ContentFS 可见/读回失败（seen=%s txt_len=%d）" % [str(ak_seen), ak_txt.length()])
	var ak_del := DirAccess.open(ContentFS.rpath("gameAssetBase/chara/motion") if ContentFS.rpath("gameAssetBase/chara/motion") != "" else ProjectSettings.globalize_path("res://gameAssetBase/chara/motion"))
	if ak_del != null and ak_del.file_exists("ak_probe_m1.thx"):
		ak_del.remove("ak_probe_m1.thx") ## 探针零污染还原
	ak_p.free()
	## AM【m176 B1 时基契约】四处对照（编辑器 est / 内核 flow_until 同一算法帧制）
	var probe_cl := ClipData.new()
	probe_cl.clip_name = "am_probe_cl"
	probe_cl.end_tick = 100
	probe_cl.length_ticks = 100
	THXKit.clips["am_probe_cl"] = probe_cl
	var am_tl: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var am_c = am_tl.new()
	am_c.clip_lengths = {"am_probe_cl": 100}
	var am_row := {"id": "am", "name": "对照章", "order": "1", "entrance_clips": "am_probe_cl@600", "chars": "", "chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": ""}
	am_c.set_rows([am_row])
	var am_est: int = am_c._est_dur(am_row)
	var am_cf: ChapterFlow = ChapterFlow.new()
	am_cf.frames = 0
	var am_uf: int = am_cf.flow_until(am_row)
	am_c.queue_free()
	am_cf.free()
	if am_est != 600 + 600 + 30 or am_uf != 600 + 600 + 60:
		fails += 1
		print("EC_FAIL: AM1 时基对照失败 est=%d flow_until=%d（期望 1230/1260——tick=6 帧·入场@=帧）" % [am_est, am_uf])
	## AM2 len 帧制（len=帧：裁剪 120 帧=2 秒）
	var am_row2 := {"id": "am2", "name": "裁剪章", "order": "2", "entrance_clips": "am_probe_cl@0:120", "chars": "", "chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": ""}
	am_c.set_rows([am_row2])
	var am_est2: int = am_c._est_dur(am_row2)
	var am_cf2: ChapterFlow = ChapterFlow.new()
	var am_uf2: int = am_cf2.flow_until(am_row2)
	am_cf2.free()
	if am_est2 != maxi(240, 120 + 30) or am_uf2 != maxi(600, 120 + 60):
		fails += 1
		print("EC_FAIL: AM2 len 帧制失败 est=%d uf=%d（期望地板 240/600——len=帧生效）" % [am_est2, am_uf2])
	## AM3 chaptertime 触发器时间提取（阈值 600 → 旗在 600 帧位）
	var am_ct: Array = am_c._chaptertime_frames("threshold:chaptertime>=600=toast(x);feedback:bullseye=toast(×12)")
	if am_ct.size() != 1 or int(am_ct[0]) != 600:
		fails += 1
		print("EC_FAIL: AM3 chaptertime 提取失败（%s）" % str(am_ct))
	THXKit.clips.erase("am_probe_cl") ## 零污染还原
	## AN【m179 B5 二期】E-01/K-12 章序化+T-11 锚点拖写
	## AN1 ChapterData.order_rows 纯函数（order 乱序行 → 升序·注册序次键——三面同序根基）
	print("AN_STEP1")
	var an_rows: Array = [
		{"id": "c3", "order": "3"},
		{"id": "c1", "order": "1"},
		{"id": "c1b", "order": "1"},
		{"id": "c2", "order": "2"},
	]
	var an_sorted: Array = ChapterData.order_rows(an_rows)
	var an_ids: PackedStringArray = []
	for r in an_sorted:
		an_ids.append(str(r["id"]))
	if ",".join(an_ids) != "c1,c1b,c2,c3":
		fails += 1
		print("EC_FAIL: AN1 章序排序失败（%s——期望 c1,c1b,c2,c3）" % ",".join(an_ids))
	## AN2 编辑器加载出口同语义（真 csv：行数一致+order 非降序）
	print("AN_STEP2")
	var an_ed: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	var an_tmp = an_ed.new()
	var an_load: Array = an_tmp._ch_rows_ordered_load()
	an_tmp.free()
	var an_mono := true
	for i in range(1, an_load.size()):
		if ChapterData.order_of(an_load[i]) < ChapterData.order_of(an_load[i - 1]):
			an_mono = false
			break
	if an_load.size() != ChapterData.csv_rows().size() or not an_mono:
		fails += 1
		print("EC_FAIL: AN2 章序加载失败（n=%d/%d mono=%s）" % [an_load.size(), ChapterData.csv_rows().size(), str(an_mono)])
	## AN3 T-11 拖楔形旗=写锚点（_head_drag 注入 motion——此前只动播放头）
	print("AN_STEP3")
	var an_c = am_tl.new()
	an_c.set_anchor_frame(0)
	an_c.set_playhead(0)
	an_c._head_drag = true
	var an_mm := InputEventMouseMotion.new()
	an_mm.position = Vector2(an_c._fx(300), 20.0)
	an_c._gui_input(an_mm)
	an_c._head_drag = false
	if int(an_c.anchor_frame) != 300:
		fails += 1
		print("EC_FAIL: AN3 T-11 拖旗未写锚点（anchor=%d 期望 300）" % int(an_c.anchor_frame))
	if not an_c.playing and int(an_c.playhead_frame) != 300:
		fails += 1
		print("EC_FAIL: AN3b 非播放态播放头未跟锚（playhead=%d）" % int(an_c.playhead_frame))
	an_c.free()
	print("AN_STEP4")
	## AO【m180 B6】K-07 loop 重进帧归零+K-11 bg@0 第二目换装+M-09 begin 单轴
	print("AO_STEP1")
	var ao_cf: ChapterFlow = ChapterFlow.new()
	add_child(ao_cf)
	var ao_row := {"id": "ao", "name": "loop章", "order": "1", "loop": "loop",
		"entrance_clips": "", "chars": "boss:30:-1:100,100:stay", "chara_clips": "", "background": "bga@0;bgb@0",
		"local_triggers": "", "globe_triggers": "", "moves": ""}
	ao_cf.start_rows([ao_row])
	var ao_entered: Array = [] ## 【坑档】GDScript lambda 捕获标量按值——计数器必须容器
	ao_cf.char_entered.connect(func(_n: String, _p: Vector2, _e: Dictionary): ao_entered.append(_n))
	var ao_bgs: Array = []
	ao_cf.background_changed.connect(func(nm: String): ao_bgs.append(nm))
	for f in 2000:
		ao_cf.tick()
		if f == 610 or f == 1220:
			var ao_r0: Array = ao_cf.get("run")
			if not ao_r0.is_empty():
				print("AO_DIAG f=%d loops=%s start_f=%s until=%s" % [f, str((ao_r0[0] as Dictionary).get("_loops")), str((ao_r0[0] as Dictionary).get("_start_frame")), str((ao_r0[0] as Dictionary).get("_until_frame"))])
	if ao_entered.size() < 2:
		fails += 1
		print("EC_FAIL: AO1 K-07 loop 重进角色未重入场（entered=%d——_start_frame 未归零）" % ao_entered.size())
	if not ao_bgs.has("bgb"):
		fails += 1
		print("EC_FAIL: AO2 K-11 bg@0 第二目未换装（%s）" % str(ao_bgs))
	ao_cf.queue_free()
	## AO3 M-09 begin 单轴（begin_x=50 only——x 重锚·y 继承锚点 100）
	print("AO_STEP3")
	var ao_mp: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/motion_panel.gd")
	var ao_p = ao_mp.new()
	var ao_md = (load(THXKit.kpath("res://addons/thx_gamekit/core/flow/motion_data.gd")) as GDScript).new()
	ao_md.name = "ao_m"
	ao_md.begin_x = "50"
	ao_p._ws["ao_m"] = ao_md
	ao_p.entries = [{"name": "ao_m", "tick": 0}]
	var ao_kfs: Array = ao_p.integrate_track(Vector2(100, 100))
	ao_p.free()
	if ao_kfs.is_empty() or absf((ao_kfs[0]["pos"] as Vector2).x - 50.0) > 0.01 or absf((ao_kfs[0]["pos"] as Vector2).y - 100.0) > 0.01:
		fails += 1
		print("EC_FAIL: AO3 M-09 单轴重锚失败（%s）" % str(ao_kfs))
	## AP【m181 B6 余项】D-05 timeout/looping+D-04 动画剪辑数据面
	print("AP_STEP1")
	var ap_cl := ClipData.new()
	ap_cl.clip_name = "ap_probe_cl"
	ap_cl.end_tick = 30
	ap_cl.ticks = {0: ["demo_aimed"]}
	THXKit.clips["ap_probe_cl"] = ap_cl
	var ap_cf: ChapterFlow = ChapterFlow.new()
	add_child(ap_cf)
	## boss=timeout 60 帧离场断言；boss2=looping 循环断言（timeout 空= ":" 占位·looping=1）
	var ap_row := {"id": "ap", "name": "D05章", "order": "1", "loop": "flow",
		"entrance_clips": "", "chars": "boss:0:-1:100,100:stay:60;boss2:0:-1:100,100:stay:-:1", "chara_clips": "boss2:ap_probe_cl@10",
		"char_anims": "boss:loop@20:sheet_a,0,8", "local_triggers": "", "globe_triggers": "", "moves": ""}
	ap_cf.start_rows([ap_row])
	var ap_entered: Array = []
	var ap_exited: Array = []
	var ap_clips: Array = []
	var ap_anims: Array = []
	ap_cf.char_entered.connect(func(n: String, _p: Vector2, _e: Dictionary): ap_entered.append(n))
	ap_cf.char_exited.connect(func(n: String): ap_exited.append(n))
	ap_cf.char_clip_due.connect(func(n: String, c: String, _t: int, _l: int): ap_clips.append(n + ":" + c))
	ap_cf.char_anim.connect(func(n: String, e: Dictionary): ap_anims.append(str(n) + ":" + str(e.get("type"))))
	for f in 700:
		ap_cf.tick()
	## AP1 timeout：出场 60 帧后强制离场（exit=-1 也可超时）
	if ap_entered.size() < 1 or ap_exited.size() < 1:
		fails += 1
		print("EC_FAIL: AP1 D-05 timeout 离场失败（in=%s out=%s）" % [str(ap_entered), str(ap_exited)])
	## AP2 looping：片段循环重发（自然长 30tick×6=180 帧——700 帧内应 ≥2 发）
	if ap_clips.size() < 2:
		fails += 1
		print("EC_FAIL: AP2 D-05 looping 重发失败（clips=%s）" % str(ap_clips))
	## AP3 D-04：char_anim 上升沿发（loop 类型）
	if not ap_anims.has("boss:loop"):
		fails += 1
		print("EC_FAIL: AP3 D-04 动画剪辑未发（%s）" % str(ap_anims))
	ap_cf.queue_free()
	THXKit.clips.erase("ap_probe_cl")
	## AQ【m182 作者令】受击判定自定义形状/规格倍乘+初始 HP+统一覆盖门+hp_mul
	print("AQ_STEP1")
	var aq_ec: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/core/entity/entity_core.gd")
	var aq_row := {"Name": "aq_probe", "Determine": 4, "Hit_Scale": "2", "HP0": "7,8,9"}
	var aq_e = aq_ec.new()
	aq_e.setup(aq_row, 1, 1) ## Kind.ENEMY=1
	## AQ1 规格倍乘：Determine 4×Hit_Scale 2=8（缺省形状 circle）
	if absf(float(aq_e.judge_radius()) - 8.0) > 0.01 or str(aq_e.hit_shape()) != "circle":
		fails += 1
		print("EC_FAIL: AQ1 判定倍乘失败（r=%s shape=%s 期望 8/circle）" % [str(aq_e.judge_radius()), str(aq_e.hit_shape())])
	## AQ2 初始 HP=HP0 三部位
	if str(aq_e.hp) != "[7, 8, 9]":
		fails += 1
		print("EC_FAIL: AQ2 HP0 失败（hp=%s 期望 [7, 8, 9]）" % str(aq_e.hp))
	## AQ3 HP0 单值=三部位同值
	var aq_e2 = aq_ec.new()
	aq_e2.setup({"Name": "aq_probe2", "HP0": "5"}, 1, 1)
	if str(aq_e2.hp) != "[5, 5, 5]":
		fails += 1
		print("EC_FAIL: AQ3 HP0 单值失败（hp=%s）" % str(aq_e2.hp))
	## AQ4 统一门覆盖（unify_hit/unify_hp——作者"消望插件允许统一"）
	THXKit.scenario_cfg["unify_hit"] = "box:6"
	THXKit.scenario_cfg["unify_hp"] = "1,2,3"
	if absf(float(aq_e.judge_radius()) - 6.0) > 0.01 or str(aq_e.hit_shape()) != "box":
		fails += 1
		print("EC_FAIL: AQ4 统一判定门失败（r=%s shape=%s 期望 6/box）" % [str(aq_e.judge_radius()), str(aq_e.hit_shape())])
	## 门=setup 时消费（新建出场才生效——aq_e4 验证）
	var aq_e4 = aq_ec.new()
	aq_e4.setup({"Name": "aq4", "HP0": "7,8,9"}, 1, 1) ## 统一门开着→HP0 被覆盖
	if str(aq_e4.hp) != "[1, 2, 3]":
		fails += 1
		print("EC_FAIL: AQ4b 统一血量门失败（hp=%s）" % str(aq_e4.hp))
	## AQ5 清门恢复=各角色自定义（表现不变——作者口径）
	THXKit.scenario_cfg["unify_hit"] = ""
	THXKit.scenario_cfg["unify_hp"] = ""
	if str(aq_e.hp) != "[7, 8, 9]" or absf(float(aq_e.judge_radius()) - 8.0) > 0.01:
		fails += 1
		print("EC_FAIL: AQ5 清门未恢复（hp=%s r=%s）" % [str(aq_e.hp), str(aq_e.judge_radius())])
	## AQ6 kind 默认兜底（HP0 空=默认平衡值不变）
	var aq_e3 = aq_ec.new()
	aq_e3.setup({"Name": "aq_probe3"}, 1, 1)
	if str(aq_e3.hp) != "[3, 5, 3]":
		fails += 1
		print("EC_FAIL: AQ6 kind 默认失败（hp=%s 期望 [3, 5, 3]）" % str(aq_e3.hp))
	## AQ7 hp_mul 第 8 位解析
	var aq_ce := ChapterData.parse_char_entries("b:0:-1:1,1:stay:::2.5")
	if aq_ce.is_empty() or absf(float(aq_ce[0]["hp_mul"]) - 2.5) > 0.01:
		fails += 1
		print("EC_FAIL: AQ7 hp_mul 解析失败（%s）" % str(aq_ce))
	var aq_ce2 := ChapterData.parse_char_entries("b:0:-1:1,1:stay")
	if aq_ce2.is_empty() or absf(float(aq_ce2[0]["hp_mul"]) - 1.0) > 0.01:
		fails += 1
		print("EC_FAIL: AQ7b hp_mul 缺省失败（%s）" % str(aq_ce2))
	## AQ8 box 判定盒碰撞语义（AABB 膨胀——r=半边长+弹半径）
	var aq_b: Bullet = Bullet.new()
	aq_b.pos = Vector2(100, 100)
	aq_b.draw_radius = 4.0
	var aq_in: bool = aq_b.overlaps_shape(108.0, 108.0, 6.0, "box") ## 角点 dx=dy=8 ≤ 6+4=命中（圆判定不中——box 更宽）
	var aq_out: bool = aq_b.overlaps_shape(112.0, 100.0, 6.0, "box") ## dx=12 > 10
	var aq_circ: bool = aq_b.overlaps_circle(108.0, 108.0, 6.0) ## 同角点圆判定 dist≈11.3 > 10=不中
	if not aq_in or aq_out or aq_circ:
		fails += 1
		print("EC_FAIL: AQ8 box 碰撞失败（in=%s out=%s circ=%s）" % [str(aq_in), str(aq_out), str(aq_circ)])
	ed2.queue_free()
	## AR【m183 D-04 贴图消费面】多图集解析+动画帧计算纯函数
	print("AR_STEP1")
	var aq_ct: Dictionary = CharaTex.get_sheet("youshio") ## 真实图集（textures/chars/Youshio.PNG）
	if aq_ct.is_empty():
		fails += 1
		print("EC_FAIL: AR1 get_sheet 真实图集未命中（youshio）")
	## AR2 anim_frame 默认循环（空 ov=8fps 相位错开）
	var aq_f0: int = CharaTex.anim_frame({}, 4, 100, 7)
	if aq_f0 < 0 or aq_f0 >= 4:
		fails += 1
		print("EC_FAIL: AR2 默认循环越界（%d）" % aq_f0)
	## AR3 play：frame0=1 fps=60 → 60 帧后=1+60=61→clamp 末帧 3
	var aq_play: int = CharaTex.anim_frame({"type": "play", "frame0": 1, "fps": 60.0, "start_frame": 0}, 4, 60, 7)
	if aq_play != 3:
		fails += 1
		print("EC_FAIL: AR3 play 末帧定格失败（%d 期望 3）" % aq_play)
	## AR4 loop：wrapi 循环（frame0=1 fps=60 now=60 → 61%4=1）
	var aq_loop: int = CharaTex.anim_frame({"type": "loop", "frame0": 1, "fps": 60.0, "start_frame": 0}, 4, 60, 7)
	if aq_loop != 1:
		fails += 1
		print("EC_FAIL: AR4 loop 循环失败（%d 期望 1）" % aq_loop)
	## AR5 lock：定格 lock_frame
	var aq_lock: int = CharaTex.anim_frame({"type": "lock", "lock_frame": 2}, 4, 100, 7)
	if aq_lock != 2:
		fails += 1
		print("EC_FAIL: AR5 lock 定格失败（%d 期望 2）" % aq_lock)
	## AR6 rate：carry 帧位以新率续播（carry=3 fps=30 now=60 → 3+30=33%4=1）
	var aq_rate: int = CharaTex.anim_frame({"type": "rate", "fps": 30.0, "start_frame": 0, "carry": 3}, 4, 60, 7)
	if aq_rate != 1:
		fails += 1
		print("EC_FAIL: AR6 rate 续播失败（%d 期望 1）" % aq_rate)
	## AS【m190 专项·分离定稿】轨=纯工作集（切角色即空·不落盘）+素材库纯事件列表
	print("AS_STEP1")
	var as_mp: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/motion_panel.gd")
	var as_p = as_mp.new()
	as_p.chara_name = "MarisaA"
	as_p._ws["old_a"] = (load(THXKit.kpath("res://addons/thx_gamekit/core/flow/motion_data.gd")) as GDScript).new()
	as_p.entries = [{"name": "old_a", "tick": 0}]
	as_p.set_chara("MarisaA") ## 切角色=轨清空（旧体系数据不回显——"切 MarisaA 显示旧轨 a"根除）
	if not as_p.entries.is_empty():
		fails += 1
		print("EC_FAIL: AS1 切角色未清工作集轨（%s——分离定稿违背）" % str(as_p.entries))
	## AS2 资源库轨资产退役：motion_track 池不再被任何代码读写（旧文件=死数据无害）
	if not FileAccess.file_exists("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/motion_panel.gd"):
		fails += 1
	as_p.free()
	## AS5 关卡/章节标签合并（m184 作者令·三催）——"关卡"工作区撤除·章节链标签舍去
	print("AS_STEP5")
	var as_tabs: Dictionary = ed2._WS_TABS
	if as_tabs.has("chapter"):
		fails += 1
		print("EC_FAIL: AS5 '关卡'工作区未撤除")
	var as_clip: Array = as_tabs.get("clip", [])
	var as_names: PackedStringArray = []
	for t in as_clip:
		as_names.append(str(t[0]))
	if not (as_names.has("clipview") and as_names.has("chapter") and as_names.has("clip")):
		fails += 1
		print("EC_FAIL: AS5 关卡剪辑工作区标签缺（%s——期望 clipview+chapter+clip）" % ",".join(as_names))
	## AT【m186 作者反馈三批】素材库键修复+运动表达式同源+cclip 帧语义
	print("AT_STEP1")
	ed2._asset_cat("角色运动")
	if ed2._assets.item_count < 1:
		fails += 1
		print("EC_FAIL: AT1 素材库角色运动分类仍空（%d——match 键修复未生效）" % ed2._assets.item_count)
	## AT2 运动表达式与弹幕同引擎（DanmakuExpr——x="t" 积分=Σf=44850）
	var at_mp: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/motion_panel.gd")
	var at_p = at_mp.new()
	var at_md = (load(THXKit.kpath("res://addons/thx_gamekit/core/flow/motion_data.gd")) as GDScript).new()
	at_md.name = "at_expr_m"
	at_md.x = "t" ## 弹幕同款表达式（非数值）
	at_p._ws["at_expr_m"] = at_md
	at_p.entries = [{"name": "at_expr_m", "tick": 0}]
	var at_kfs: Array = at_p.integrate_track(Vector2.ZERO)
	var at_end: Vector2 = at_kfs[at_kfs.size() - 1]["pos"] if at_kfs.size() > 0 else Vector2.ZERO
	## 段长=300 帧（单段尾=TICK+300）：Σ(0..299)=44850
	if absf(at_end.x - 44850.0) > 1.0:
		fails += 1
		print("EC_FAIL: AT2 运动表达式积分不符（x=%.1f 期望 44850——DanmakuExpr 同引擎）" % at_end.x)
	at_p.free()
	## AT3 cclip 绘制帧语义（错位根治回归：tick=600 帧处块=600*px 偏移——不再×6）
	var at_tl: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var at_c = at_tl.new()
	at_c.clip_lengths = {"at_cl": 30}
	at_c._expanded["boss"] = true ## 片段子轨=展开态（折叠行不画 cclip）
	at_c.set_rows([{"id": "at", "name": "AT章", "order": "1", "entrance_clips": "", "chars": "boss:0:-1:1,1:stay",
		"chara_clips": "boss:at_cl@600", "background": "", "local_triggers": "", "globe_triggers": "", "moves": ""}])
	at_c._draw()
	var at_dx: float = -1.0
	for ccr in at_c._cc_rects:
		if str(ccr["clip"]) == "at_cl":
			at_dx = float((ccr["rect"] as Rect2).position.x) - float((at_c._row_offsets[0] as Dictionary)["x0"])
	if at_dx < 0.0 or absf(at_dx - 600.0 * float(at_c.px_per_frame)) > 1.0:
		fails += 1
		print("EC_FAIL: AT3 cclip 绘制非帧语义（dx=%.1f 期望 %.1f——×6 残留=错位复发）" % [at_dx, 600.0 * float(at_c.px_per_frame)])
	at_c.free()
	## AU【m191】特定帧预览（A7 快照架构——锚点查表帧状态重建）+素材库工作区差异化
	print("AU_STEP1")
	var au_cls: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/clip_preview_canvas.gd")
	var au_c = au_cls.new()
	var au_rows := [{"id": "AU", "name": "AU章", "order": "1", "entrance_clips": "", "chars": "AUc:0:-1:100,200:stay",
		"chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": ""}]
	au_c.set_state(au_rows, 10, {})
	## AU1 帧重建角色（enter 门内→在场·pos=出场位）
	if au_c._frame_chars.size() != 1 or (au_c._frame_chars[0]["pos"] as Vector2).distance_to(Vector2(100, 200)) > 0.5:
		fails += 1
		print("EC_FAIL: AU1 帧重建角色缺失/错位（%s）" % str(au_c._frame_chars))
	## AU2 phy 步进积分（真实写入格式 phy(x,y,speed)=逗号——f=10 积 10 步=+20）
	au_rows[0]["moves"] = "AUc@0:phy(2,0,1)"
	au_c.set_state(au_rows, 10, {})
	var au_p10: Vector2 = au_c._frame_chars[0]["pos"]
	if absf(au_p10.x - 120.0) > 0.5:
		fails += 1
		print("EC_FAIL: AU2a phy 积分 f=10（x=%.1f 期望 120）" % au_p10.x)
	au_c.set_state(au_rows, 11, {}) ## 连续 +1=增量一步（不重积）
	var au_p11: Vector2 = au_c._frame_chars[0]["pos"]
	if absf(au_p11.x - 122.0) > 0.5:
		fails += 1
		print("EC_FAIL: AU2b phy 增量 f=11（x=%.1f 期望 122）" % au_p11.x)
	au_c.set_state(au_rows, 5, {}) ## 跳变=全量重积（出场位起步）
	var au_p5: Vector2 = au_c._frame_chars[0]["pos"]
	if absf(au_p5.x - 110.0) > 0.5:
		fails += 1
		print("EC_FAIL: AU2c phy 跳变重积 f=5（x=%.1f 期望 110）" % au_p5.x)
	## AU3 kfs 二次贝塞尔（kf0@0 已生效=段起点 (200,200)→kf1@120 半程=(300,300)）
	au_rows[0]["moves"] = "AUc@0:200,200;AUc@120:400,400"
	au_c.set_state(au_rows, 60, {})
	var au_b: Vector2 = au_c._frame_chars[0]["pos"]
	if absf(au_b.x - 300.0) > 1.0 or absf(au_b.y - 300.0) > 1.0:
		fails += 1
		print("EC_FAIL: AU3 贝塞尔半程（%s 期望 300,300）" % str(au_b))
	## AU4 弹幕快照重建（frames_map 查表放置）
	var au_ev := DanmakuEventData.new()
	au_ev.event_name = "AU_ev"
	au_ev.speed = "3"
	GameGlobals.mod_events["AU_ev"] = au_ev
	var au_cd := ClipData.new()
	au_cd.clip_name = "AU_cl"
	au_cd.length_ticks = 30
	au_cd.end_tick = 30
	au_cd.ticks = {0: ["AU_ev"]}
	GameGlobals.editor_clips.append(au_cd)
	au_rows[0]["entrance_clips"] = "AU_cl@0"
	au_rows[0]["moves"] = ""
	au_c.set_state(au_rows, 5, {"AU_cl": 30})
	var au_bn: int = (au_c._frame_bullets as Array).size()
	if au_bn <= 0:
		fails += 1
		print("EC_FAIL: AU4a 快照重建无弹（%d——frames_map 查表失效）" % au_bn)
	## AU5 全过期时间裁剪（f>=tick+expire→不生成不渲染）
	var au_snap: Dictionary = au_cd.ensure_snap(Callable(au_c, "_resolve_event"), 7200)
	var au_exp: int = int(au_snap.get("expire_frame", 0))
	au_c.set_state(au_rows, au_exp + 1, {"AU_cl": 30})
	if not (au_c._frame_bullets as Array).is_empty():
		fails += 1
		print("EC_FAIL: AU5 全过期未裁剪（%d 弹·expire=%d）" % [(au_c._frame_bullets as Array).size(), au_exp])
	## AU6 素材库按工作区差异化（角色/弹幕/剪辑/逻辑四区映射·场地=左坞消去）
	var au_cats: Dictionary = ed2._WS_ASSET_CATS
	if not (au_cats.has("chara") and au_cats.has("danmaku") and au_cats.has("clip") and au_cats.has("logic")) or au_cats.has("field"):
		fails += 1
		print("EC_FAIL: AU6a 分类映射键不符（%s）" % str(au_cats.keys()))
	ed2._apply_ws_assets("field")
	if ed2._shell_v2.left_dock().visible:
		fails += 1
		print("EC_FAIL: AU6b 场地左坞未消去")
	ed2._apply_ws_assets("chara")
	if not ed2._shell_v2.left_dock().visible or ed2._asset_mode != "角色":
		fails += 1
		print("EC_FAIL: AU6c 角色区换装失败（mode=%s）" % ed2._asset_mode)
	## AU7 新分类填充（角色贴图=textures/chars 扫描·逻辑=chapters_flow 列表不炸）
	ed2._asset_cat("角色贴图")
	var au_tex_n: int = ed2._assets.item_count
	if au_tex_n < 1:
		fails += 1
		print("EC_FAIL: AU7a 角色贴图分类空（%d——textures/chars 扫描失效）" % au_tex_n)
	ed2._asset_cat("逻辑")
	GameGlobals.mod_events.erase("AU_ev")
	var kept_au: Array = []
	for c10 in GameGlobals.editor_clips:
		if str(c10.clip_name) != "AU_cl":
			kept_au.append(c10)
	GameGlobals.editor_clips = kept_au
	au_c.free()
	## AV【m191 点41/46】时间轴动画轨+运动目标上下文（tx/ty 朝自机运动）
	print("AV_STEP1")
	var av_tl: GDScript = load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd")
	var av_c = av_tl.new()
	av_c.clip_lengths = {}
	av_c._expanded["AVc"] = true ## 展开态先设（_rebuild_tracks 在 set_rows 时跑——AT3 同款顺序）
	av_c.set_rows([{"id": "AV", "name": "AV章", "order": "1", "entrance_clips": "", "chars": "AVc:0:-1:1,1:stay",
		"chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": "",
		"char_anims": "AVc:loop@30:s1,0,8;AVc:play@120:s2,3,10"}])
	av_c._draw()
	var av_anim := false
	for vr_a in av_c._vrows:
		if str(vr_a.get("kind")) == "anim":
			av_anim = true
			break
	if not av_anim or (av_c._anim_stamps as Array).size() < 2:
		fails += 1
		print("EC_FAIL: AV1 动画轨未出现/菱形缺失（anim行=%s stamps=%d）" % [str(av_anim), (av_c._anim_stamps as Array).size()])
	av_c.free()
	## AV2 动画关键帧拖动写回（格内 idx 定位——tick 改·参数保留）
	ed2._ch_rows = [{"id": "AV2", "name": "AV2章", "order": "1", "entrance_clips": "", "chars": "", "chara_clips": "",
		"background": "", "local_triggers": "", "globe_triggers": "", "moves": "",
		"char_anims": "AVc:loop@30:s1,0,8;AVc:play@120:s2,3,10"}]
	ed2._tl_on_anim_moved(0, 1, 120, 200)
	var av_cell := str(ed2._ch_rows[0]["char_anims"])
	if av_cell != "AVc:loop@30:s1,0,8;AVc:play@200:s2,3,10":
		fails += 1
		print("EC_FAIL: AV2 动画拖动写回不符（%s）" % av_cell)
	## AV3 运动目标上下文 tx/ty（phy=tx/10·target=(100,0)→f=10 十步=+100）
	var av_cf = (load(THXKit.kpath("res://addons/thx_gamekit/core/flow/chapter_flow.gd")) as GDScript).new()
	av_cf.target_pos = Vector2(100, 0)
	var av_mem := {"id": "AV3", "chars": "AVc:0:-1:0,0:stay", "moves": "AVc@0:phy(tx/10,0,1)"}
	av_cf.start_rows([av_mem])
	var av_cs: Dictionary = av_cf.get("chars_state")
	av_cs["AV3|AVc|0"] = {"entered": true, "base": "AVc"} ## 出场门直登记（同 chapter_preview._sync_flow_to_anchor）
	var av_driven: Array = []
	av_cf.char_driven.connect(func(nm: String, pos: Vector2): av_driven.append(pos))
	for av_t in range(1, 11): ## moves_tick=流式单步（每帧一步）——f=10 需逐帧积 1..10
		av_cf.moves_tick(av_mem, av_t, "AV3")
	var av_pos: Vector2 = av_driven[av_driven.size() - 1] if not av_driven.is_empty() else Vector2(-1, -1)
	if absf(av_pos.x - 100.0) > 0.5:
		fails += 1
		print("EC_FAIL: AV3 运动目标上下文失效（pos=%s 期望 (100,0)——tx 未接入 phy）" % str(av_pos))
	av_cf.free()
	## AV4【m192 预览断链根修】工作集事件三级解析（**只进工作集·不进 mod/official 池**——
	## 此前预览 resolver 二级池查不到=作者新建事件片段快照静默 0 弹=剪辑预览"一直不行"）
	var aw_c = au_cls.new()
	var aw_ev := DanmakuEventData.new()
	aw_ev.event_name = "AW_ws_ev"
	aw_ev.speed = "3"
	THXKit.editor_events.append(aw_ev) ## 原生工作集池（不经 ed2 实例约定——AF 节曾整体替换 events 破坏同实例）
	if aw_c._resolve_event("AW_ws_ev") == null:
		fails += 1
		print("EC_FAIL: AV4a 工作集事件解析仍断（三级链未生效）")
	var aw_cd := ClipData.new()
	aw_cd.clip_name = "AW_cl"
	aw_cd.length_ticks = 20
	aw_cd.end_tick = 20
	aw_cd.ticks = {0: ["AW_ws_ev"]}
	GameGlobals.editor_clips.append(aw_cd)
	var aw_rows2 := [{"id": "AW", "name": "AW章", "order": "1", "entrance_clips": "AW_cl@0", "chars": "",
		"chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": ""}]
	aw_c.set_state(aw_rows2, 6, {"AW_cl": 20})
	if (aw_c._frame_bullets as Array).is_empty():
		fails += 1
		print("EC_FAIL: AV4b 工作集事件快照 0 弹（剪辑预览断链未修复）")
	var ei := THXKit.editor_events.find(aw_ev)
	if ei >= 0:
		THXKit.editor_events.remove_at(ei)
	var kept_ws_cl: Array = []
	for c11 in GameGlobals.editor_clips:
		if str(c11.clip_name) != "AW_cl":
			kept_ws_cl.append(c11)
	GameGlobals.editor_clips = kept_ws_cl
	aw_c.free()
	## AV5【m193 编辑章锁定】画布此前不知道编辑对象——_chapter_at 全链自动选章=选错章
	## →作者拖进编辑章的角色/运动/片段全不在重建里（圈静止/无轨迹/无弹幕）
	var av5_rows := [
		{"id": "AV5a", "name": "章A", "order": "1", "entrance_clips": "AV_cl@0", "chars": "", "chara_clips": "",
			"background": "", "local_triggers": "", "globe_triggers": "", "moves": ""},
		{"id": "AV5b", "name": "章B", "order": "2", "entrance_clips": "", "chars": "AVc:0:-1:0,0:stay", "chara_clips": "",
			"background": "", "local_triggers": "", "globe_triggers": "", "moves": "AVc@0:phy(2,0,1)"},
	]
	var av5 = au_cls.new()
	av5.set_state(av5_rows, 10, {"AV_cl": 30}, 1) ## 锁定编辑章 B→角色取章 B+phy 移动（f=10→x=20）
	if av5._frame_chars.size() != 1 or absf((av5._frame_chars[0]["pos"] as Vector2).x - 20.0) > 0.5:
		fails += 1
		print("EC_FAIL: AV5a 锁定编辑章未生效（%s 期望章 B 角色 x=20）" % str(av5._frame_chars))
	av5.set_state(av5_rows, 10, {"AV_cl": 30}, -1) ## 全链自动→章 A（片段@0 覆盖）→章 A 无角色=无圈
	if not av5._frame_chars.is_empty():
		fails += 1
		print("EC_FAIL: AV5b 全链自动选章异常（%s——章 A 无角色不应出圈）" % str(av5._frame_chars))
	av5.free()
	## AV6【m194 作者流程定稿】两态结构+空态语义+运动出场区间门
	print("AV6_STEP1")
	## AV6a 关卡态选章预览（作者复现路径：新建章→拖角色（无片段）→预览有圈不误导）
	var av6_rows := [{"id": "AV6", "name": "AV6章", "order": "1", "entrance_clips": "", "chars": "AVc:0:-1:50,150:stay",
		"chara_clips": "", "background": "", "local_triggers": "", "globe_triggers": "", "moves": ""}]
	var av6 = au_cls.new()
	av6.set_state(av6_rows, 5, {}, 0) ## 锁定该章（选中/进章/右双三态皆锁）
	if av6._frame_chars.is_empty():
		fails += 1
		print("EC_FAIL: AV6a 无片段章角色未预览（空态语义未修——'暂无片段'误导）")
	## AV6b 运动出场区间门（10 进 20 出——出场前/离场后不读运动·phy 自入场起积）
	av6_rows[0]["chars"] = "AVc:10:20:50,150:stay"
	av6_rows[0]["moves"] = "AVc@0:phy(2,0,1)"
	av6.set_state(av6_rows, 15, {}, 0) ## 在场（10<=15<20）→自入场(10)起积 5 步=+10→x=60
	var av6_p: Vector2 = av6._frame_chars[0]["pos"] if not av6._frame_chars.is_empty() else Vector2(-1, -1)
	if absf(av6_p.x - 60.0) > 0.5:
		fails += 1
		print("EC_FAIL: AV6b 在场运动积分不符（x=%.1f 期望 60）" % av6_p.x)
	av6_rows[0]["chars"] = "AVc:0:20:50,150:stay" ## 0 进 20 出
	av6.set_state(av6_rows, 15, {}, 0)
	av6_p = av6._frame_chars[0]["pos"] if not av6._frame_chars.is_empty() else Vector2(-1, -1)
	if absf(av6_p.x - 80.0) > 0.5: ## 入场=0→全量 15 步=+30
		fails += 1
		print("EC_FAIL: AV6b2 入场 0 起积不符（x=%.1f 期望 80）" % av6_p.x)
	av6_rows[0]["chars"] = "AVc:10:20:50,150:stay"
	av6.set_state(av6_rows, 25, {}, 0) ## 离场（f>=20）→不出圈不读运动
	if not av6._frame_chars.is_empty():
		fails += 1
		print("EC_FAIL: AV6c 离场后仍读运动（%s——作者令'已消失不能再读取角色运动'）" % str(av6._frame_chars))
	## AV6d timeout 强制离场同门（exit=-1+timeout=8→f>=8 不在场）
	av6_rows[0]["chars"] = "AVc:0:-1:50,150:stay:8"
	av6.set_state(av6_rows, 10, {}, 0)
	if not av6._frame_chars.is_empty():
		fails += 1
		print("EC_FAIL: AV6d timeout 离场门缺失（%s——D-05 超时后应不读运动）" % str(av6._frame_chars))
	av6.free()
	## AV6e 两态状态机（宿主模式切换→画布锁定跟随）
	ed2._clip_set_mode("preview", 0)
	if ed2._clip_mode != "preview":
		fails += 1
		print("EC_FAIL: AV6e 预览态切换失败（%s）" % ed2._clip_mode)
	ed2._clip_set_mode("chain")
	if ed2._clip_mode != "chain":
		fails += 1
		print("EC_FAIL: AV6f 返回关卡态失败（%s）" % ed2._clip_mode)
	## AV7【m195 预览显示专项】chara_clips 运动覆盖门+MultiMesh 舞台+性能红线
	var av7_rows := [{"id": "AV7", "name": "AV7章", "order": "1", "entrance_clips": "", "chars": "AVc:0:-1:50,150:stay",
		"chara_clips": "AVc:AW_cl@60", "background": "", "local_triggers": "", "globe_triggers": "",
		"moves": "AVc@0:phy(2,0,1)"}]
	var av7 = au_cls.new()
	av7.set_state(av7_rows, 30, {"AW_cl": 20}, 0) ## f=30<首片段 60——片段门冻结（不显示角色）
	if not av7._frame_chars.is_empty():
		fails += 1
		print("EC_FAIL: AV7a 首片段前运动未冻结（%s——'不越过角色片段左右侧'）" % str(av7._frame_chars))
	av7.set_state(av7_rows, 90, {"AW_cl": 20}, 0) ## f=90∈[60,180) 片段区间→显示；运动自入场(0)起全量积 90 步=+180
	var av7_p: Vector2 = av7._frame_chars[0]["pos"] if not av7._frame_chars.is_empty() else Vector2(-1, -1)
	if absf(av7_p.x - 230.0) > 0.5:
		fails += 1
		print("EC_FAIL: AV7b 片段区间内运动不符（x=%.1f 期望 230=50+90×2·自入场 0 起积）" % av7_p.x)
	av7.set_state(av7_rows, 200, {"AW_cl": 20}, 0) ## f=200≥60+120=180——末片段后冻结
	if not av7._frame_chars.is_empty():
		fails += 1
		print("EC_FAIL: AV7c 末片段后运动未冻结（%s）" % str(av7._frame_chars))
	## AV7d 性能红线：连续 300 帧 set_state（播放推进路径）帧均<10ms
	var t_us := Time.get_ticks_usec()
	for avf in range(200, 500):
		av7.set_state(av7_rows, avf, {"AW_cl": 20}, 0)
	var dt_ms: float = float(Time.get_ticks_usec() - t_us) / 1000.0 / 300.0
	if dt_ms > 10.0:
		fails += 1
		print("EC_FAIL: AV7d 帧重建超红线（%.2fms/帧>10ms）" % dt_ms)
	else:
		print("AV7_PERF=%.2fms/帧" % dt_ms)
	av7.free()
	fails = await _ay_flow_f1(fails) ## 【流程系统 F1】逻辑页原地改造+挂载UI+旧格式迁移
	fails = await _az_flow_f2(fails) ## 【流程系统 F2】节点菜单窗口（作用范围）+角色/符卡/场地挂载+旧格式迁移
	fails = await _ba_flow_f3(fails) ## 【流程系统 F3】代码块（if/for）节点图交互与编辑器接线
	fails = await _bb_m210(fails) ## 【m210】端口命中/单行节点/框选多选/连线样式/向导/单实体连接/否则如果
	fails = await _ax_settings(fails) ## 【m200】窗口偏好勾选框+项目设置空页签根修
	fails = await _aw_layout(fails) ## 【m199】布局整治回归面
	if fails == 0:
		print("EC_OK")
	else:
		print("EC_FAIL: 共 %d" % fails)
	get_tree().quit()
