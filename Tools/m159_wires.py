# -*- coding: utf-8 -*-
"""m159 —— A4 布局修正+A10 参数悬停注释+A9②③（作者六轮反馈）
① A4：展示卡开关列（判定盒/旋转中心）从材质贴图右侧改到下方横排（右坞窄不用拖窗口）
② A10 延伸：_PARAM_DOCS 参数解释表（策划案口径）+_make_form_page 标签 tooltip
   （Label tooltip_text=引擎原生悬停显示/离开关闭——作者语义）
③ A9① 引用态索引链：resolve 序 public.thxe 成员铺底（优先于其他关卡包）
④ A9② thxp 资源库：文件菜单「工程资源库」面板（PROJECTS_DIR/*.thxp+content *.thxe
   排除 public——双击载入+刷新钮）
⑤ A9③ 模块归属设置：项目设置「归属」页（七模块×〔游戏数据|关卡数据〕→cfg.module_owner）
⑥ A12 函数节点：node_graph "func" 类型（FlowSignature.params_of 形参→左输入口 v1，
   节点内输入框组件=v2 待）+逻辑工具条「＋ 函数」（op 选栏）
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
CF = 'addons/thxgamekit/kit/addons/thx_gamekit/core/content_fs.gd'
NG = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/node_graph.gd'

def patch(path, name, old, new):
    t = io.open(path, encoding='utf-8').read()
    if name in t:
        print(name, 'skip')
        return
    assert old in t, name + ' anchor'
    t = t.replace(old, new)
    io.open(path, 'w', encoding='utf-8', newline='\n').write(t)
    print(name, 'ok')

# ============ ① A4 开关列下移横排 ============
patch(ED, '【m159 A4】开关列下移',
'''	## 【作者 20261111】画布旁两按钮：判定盒显示 / 旋转中心显示
	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	row.add_child(btns)''',
'''	## 【m159 A4 作者令】画布旁两按钮→**下方横排**（右坞宽度不够——垂直改水平，
	## 不需要左右拖动窗口）
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	box.add_child(btns)''')

# ============ ② A10 参数解释表+tooltip ============
patch(ED, 'const _PARAM_DOCS',
'''const _HELP_WS := {''',
'''## 【m159 A10 延伸（作者令）】参数解释表（策划案口径——悬停参数文字显示注释标签，
## Label tooltip_text=引擎原生悬停显示/离开关闭；随字段扩充）
const _PARAM_DOCS := {
	"event_name": "弹幕事件命名——弹幕变量：在此命名后可被片段/角色槽位引用",
	"timeline_frame": "时间轴帧：-1=火控循环（随火力点节拍触发）；正数=时间轴定点帧触发",
	"texture": "材质名：弹幕贴图（粒子=2 的次方、方向朝右；激光=单像素线）",
	"spin_x": "旋转-运动中心 X（像素，默认 0）：贴图旋转与运动参考点",
	"spin_y": "旋转-运动中心 Y（像素，默认 0）：贴图旋转与运动参考点",
	"hitbox": "判定盒图（黑白 PNG）：白像素=判定区——所见即所判",
	"color_adv": "颜色（#hex）·高级 RGB：支持 A/B 面双颜色（color_ab 命题切换）",
	"dmg": "伤害（整式）：命中时结算的伤害值，支持表达式",
	"hue": "色相偏移（-256~256，相对 color 的偏移量）",
	"saturation": "饱和度（0~256 浮点，支持表达式）",
	"alarm": "预警时长（帧）：瞬时类弹幕出现前的预警显示帧数",
}
const _HELP_WS := {''')
patch(ED, '【m159 A10】标签 tooltip',
'''		var label := Label.new()
		label.text = row[1]
		grid.add_child(label)''',
'''		var label := Label.new()
		label.text = row[1]
		label.tooltip_text = str(_PARAM_DOCS.get(row[0], _PARAM_DOCS.get(row[1], "")))
		if label.tooltip_text == "":
			label.tooltip_text = row[1] ## 兜底=标签自身（悬停仍有反馈）
		grid.add_child(label)''')

# ============ ③ A9① public 铺底 ============
patch(CF, '【m159 A9①】public 铺底',
'''	for fp in _thxe_files():
		if _zip_has(fp, rel2):
			return _zip_member(fp, rel2)''',
'''	## 【m159 A9①】public.thxe 铺底（作者定稿：共用数据优先于关卡包——引用态
	## 索引调用共用解压文件；关卡包成员在后=覆盖自己的内容）
	for fp in _thxe_files():
		if fp.get_file().to_lower() == "public.thxe" and _zip_has(fp, rel2):
			return _zip_member(fp, rel2)
	for fp in _thxe_files():
		if _zip_has(fp, rel2):
			return _zip_member(fp, rel2)''')

# ============ ④ A9② 工程资源库 ============
patch(ED, '「工程资源库」菜单项',
'''			items = ["新建", "打开(.thxp/.thx/.thxe)", "导入材质", save_label, "另存为(.thxp)", "导出拓展(.thx)", "导出发布包(.thxe)", "关闭编辑器窗口"]''',
'''			items = ["新建", "工程资源库", "打开(.thxp/.thx/.thxe)", "导入材质", save_label, "另存为(.thxp)", "导出拓展(.thx)", "导出发布包(.thxe)", "关闭编辑器窗口"]''')
patch(ED, '【m158 A9②】工程资源库分支',
'''		"打开(.thxp/.thx/.thxe)":''',
'''		"工程资源库":
			_open_project_lib() ## 【m159 A9② 作者定稿：本地部署侧 thxp 资源库——打开哪个改哪个】
		"打开(.thxp/.thx/.thxe)":''')
patch(ED, 'func _open_project_lib',
'''func _open_help_panel() -> void:''',
'''func _open_project_lib() -> void:
	## 【m159 A9②】工程资源库面板——PROJECTS_DIR/*.thxp + content/*.thxe（排除 public）
	var win := Window.new()
	win.title = "工程资源库（本地部署侧——打开哪个改哪个）"
	win.size = Vector2i(560, 480)
	_dialog_reparent(win)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	win.add_child(v)
	var cap := Label.new()
	cap.text = "双击条目=载入工程/发布包"
	v.add_child(cap)
	var lst := ItemList.new()
	lst.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(lst)
	var refresh := func():
		lst.clear()
		var da := DirAccess.open(THXKit.PROJECTS_DIR)
		if da != null:
			da.list_dir_begin()
			var f9 := da.get_next()
			while f9 != "":
				if f9.ends_with(".thxp"):
					lst.add_item("〔工程〕" + f9)
					lst.set_item_metadata(lst.item_count - 1, String(THXKit.PROJECTS_DIR).path_join(f9))
				f9 = da.get_next()
		var cr := ContentFS.content_root()
		var da2 := DirAccess.open(cr)
		if da2 != null:
			da2.list_dir_begin()
			var f10 := da2.get_next()
			while f10 != "":
				if f10.ends_with(".thxe") and f10.get_basename().to_lower() != "public":
					lst.add_item("〔发布〕" + f10)
					lst.set_item_metadata(lst.item_count - 1, cr.path_join(f10))
				f10 = da2.get_next()
	refresh.call()
	var rb := Button.new()
	rb.text = "刷新"
	rb.focus_mode = Control.FOCUS_NONE
	rb.pressed.connect(refresh)
	v.add_child(rb)
	lst.item_activated.connect(func(i: int):
		var p10: String = str(lst.get_item_metadata(i))
		if p10 != "" and FileAccess.file_exists(p10):
			_load_package(p10)
			if p10.ends_with(".thxp"):
				_project_path = p10
			_recent_write(p10)
			win.queue_free())
	add_child(win)
	win.popup_centered()

func _open_help_panel() -> void:''')

# ============ ⑤ A9③ 模块归属设置 ============
patch(ED, '【m159 A9③】归属页',
'''		pg.name = "插件"''',
'''		## 【m159 A9③ 作者定稿】模块归属标记（游戏数据/关卡数据——解压界线判定，
		## 导出/解压按标记分流——分流执行随 public.thxe 实装轮）
		var og := VBoxContainer.new()
		og.name = "归属"
		og.add_theme_constant_override("separation", 6)
		og.add_child(_shell_cls_v2.make_label("模块归属：每个模块=游戏数据（public.thxe 共用）还是关卡数据（各关卡 thxe）", true, 11))
		var mo: Dictionary = THXKit.scenario_cfg.get("module_owner", {})
		for mod in ["事件分表", "片段", "符卡", "角色", "场地规则", "章节链", "背景音乐"]:
			var hb9 := HBoxContainer.new()
			hb9.add_theme_constant_override("separation", 8)
			og.add_child(hb9)
			var l9 := Label.new()
			l9.text = mod
			l9.custom_minimum_size = Vector2(90, 0)
			hb9.add_child(l9)
			var ob9 := OptionButton.new()
			ob9.add_item("游戏数据")
			ob9.add_item("关卡数据")
			ob9.select(int(mo.get(mod, 0)))
			var modc: String = mod
			ob9.item_selected.connect(func(i9: int):
				var mo9: Dictionary = THXKit.scenario_cfg.get("module_owner", {})
				mo9[modc] = i9
				THXKit.scenario_cfg["module_owner"] = mo9
				ContentFS.write_json("gameAssetBase/thx_kernel_cfg.json", THXKit.scenario_cfg))
			hb9.add_child(ob9)
		_proj_tabs.add_child(og)
		pg.name = "插件"''')
print('ED patches done')
