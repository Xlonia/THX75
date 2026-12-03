# -*- coding: utf-8 -*-
"""m158 —— A9 方案定稿落地①（public 保留名+损坏哨兵）+A4 右坞工具标签+A10 指引窗
A9（作者三点定稿——见 20261203_A9_本地部署方案定稿.md）：
  ①保存侧：工程命名 public（大小写不敏感）=保留名拒绝（共用包名）
  ②运行侧：public.thxe 损坏（存在但 open 失败）=响亮提示（覆盖实锤——启动前强制改名语义）
  ③引用态索引/thxp 资源库/模块归属设置=下轮（排期已入 A9 文档）
A4：右坞〔色板|展示|工具〕第三标签——变量/运算目录常驻（搜索+分类+双击插入焦点表达式框）
A10：双击"/"呼出指引窗（当前工作区说明+常用键位+可关闭；输入态豁免——作者令）
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
CF = 'addons/thxgamekit/kit/addons/thx_gamekit/core/content_fs.gd'
TCF = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

def patch(path, name, old, new):
    t = io.open(path, encoding='utf-8').read()
    if name in t:
        print(name, 'skip')
        return
    assert old in t, name + ' anchor'
    t = t.replace(old, new)
    io.open(path, 'w', encoding='utf-8', newline='\n').write(t)
    print(name, 'ok')

# ============ A9① public 保留名（保存侧） ============
patch(ED, '【m158 A9】public 保留名',
'''	_draft_stash() ## 【draft 20261025d】保存前暂存修改前内容
	_collect_form()''',
'''	## 【m158 A9①】public=共用数据保留名（作者定稿：用户不能将关卡工程命名为
	## public——共用数据包 public.thxe 与所有关卡解压后互不打架；文件层面重命名
	## 导致覆盖=启动前强制要求其一改名——源头拦截）
	if path.get_file().get_basename().to_lower() == "public":
		_set_status("拒存：public 为共用数据保留名（public.thxe）——请改用其他工程名")
		return
	_draft_stash() ## 【draft 20261025d】保存前暂存修改前内容
	_collect_form()''')

# ============ A9② ContentFS public.thxe 损坏哨兵 ============
patch(CF, '【m158 A9②】public.thxe 损坏哨兵',
'''	for fp in _thxe_files():''',
'''	## 【m158 A9②】public.thxe 哨兵（作者定稿：共用数据包——覆盖/损坏=响亮提示，
	## 启动前强制要求改名语义；打标协议随 public.thxe 实装轮细化）
	for fp in _thxe_files():
		if fp.get_file().to_lower() == "public.thxe":
			var zpub := ZIPReader.new()
			if zpub.open(fp) != OK:
				push_error("[ContentFS] ⚠ 共用数据包 public.thxe 损坏或被覆盖——请恢复该文件或将冲突的关卡包改名（public 为保留名）")
			else:
				zpub.close()''')

# ============ A4 右坞第三标签「工具」 ============
patch(ED, '【m158 A4】右坞工具标签（tab.add_child(pv) 后）',
'''	pvops.add_child(_shell_cls_v2.make_label("Z=按住循环发射", true, 10))
	tab.add_child(pv)
	return tab''',
'''	pvops.add_child(_shell_cls_v2.make_label("Z=按住循环发射", true, 10))
	tab.add_child(pv)
	tab.add_child(_build_dm_tool_tab()) ## 【m158 A4】工具标签（变量/运算目录常驻）
	return tab''')
patch(ED, 'func _build_dm_tool_tab',
'''func _build_dm_dock_right() -> Control:''',
'''func _build_dm_tool_tab() -> Control:
	## 【m158 A4】右坞工具标签——变量/运算目录常驻（搜索+分类+双击插入焦点表达式框）
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	var cat_o := OptionButton.new()
	for c in TOOL_CATS:
		cat_o.add_item(c)
	v.add_child(cat_o)
	var search := LineEdit.new()
	search.placeholder_text = "搜索变量/运算…"
	v.add_child(search)
	var lst := ItemList.new()
	lst.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(lst)
	var tip := Label.new()
	tip.text = "双击条目=插入到最近编辑的表达式框（先点击目标输入框）"
	tip.add_theme_font_size_override("font_size", 11)
	v.add_child(tip)
	var rebuild := func():
		lst.clear()
		var kw := search.text.strip_edges()
		for entry in _tool_entries(cat_o.selected, kw):
			lst.add_item(entry)
		if lst.item_count == 0:
			lst.add_item("（无匹配条目）")
	cat_o.item_selected.connect(func(_i: int): rebuild.call())
	search.text_changed.connect(func(_t: String): rebuild.call())
	rebuild.call()
	lst.item_activated.connect(func(i: int):
		if i >= 0 and i < lst.item_count:
			var txt := lst.get_item_text(i)
			var ins := txt
			var pi2 := txt.find("→ ")
			if pi2 >= 0:
				ins = txt.substr(pi2 + 2)
			_expr_insert(ins))
	return v

func _tool_entries(cat: int, kw: String) -> Array:
	## 工具目录条目（复用 TOOL 目录数据——name+插入形态）
	var out: Array = []
	var cat_name: String = TOOL_CATS[cat] if cat >= 0 and cat < TOOL_CATS.size() else ""
	for row9 in _TOOL_LOOKUP:
		if str(row9[1]) != cat_name:
			continue
		if kw != "" and not str(row9[0]).contains(kw):
			continue
		out.append("%s → %s" % [str(row9[0]), str(row9[2])])
	return out

func _expr_insert(txt: String) -> void:
	## 插入到最近焦点表达式框（_expr_insert_target 机制）
	var target: LineEdit = _expr_insert_target
	if target == null or not is_instance_valid(target):
		_set_status("先点击目标表达式输入框，再双击条目插入")
		return
	target.text += txt
	target.emit_signal("text_submitted", target.text)
	_set_status("已插入：%s" % txt)

func _build_dm_dock_right() -> Control:''')

# ============ A10 双击"/"指引窗 ============
patch(ED, '【m158 A10】双击斜杠指引窗',
'''	## 【m154 A2 作者模型】空格=从锚点播放/暂停（剪辑/关卡 ws；输入态让路——双击"/"同款豁免）''',
'''	## 【m158 A10】双击"/"=呼出指引窗（当前工作区说明+常用键位；输入态豁免）
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SLASH:
		var fo9: Control = get_viewport().gui_get_focus_owner()
		if not (fo9 is LineEdit or fo9 is TextEdit):
			var now := Time.get_ticks_msec()
			if now - _slash_last < 400:
				_slash_last = 0
				get_viewport().set_input_as_handled()
				_open_help_panel()
			else:
				_slash_last = now
	## 【m154 A2 作者模型】空格=从锚点播放/暂停（剪辑/关卡 ws；输入态让路——双击"/"同款豁免）''')
patch(ED, 'var _slash_last := 0',
'''var _expr_insert_target: LineEdit = null''',
'''var _expr_insert_target: LineEdit = null
var _slash_last := 0 ## 【m158 A10】双击"/"计时
var _help_panel: PanelContainer = null''')
patch(ED, 'func _open_help_panel',
'''func _tool_entries(cat: int, kw: String) -> Array:''',
'''const _HELP_WS := {
	"danmaku": "弹幕工作区：中央=参数面板（通用参数/弹幕表达/使用者）；右坞=色板（含事件颜色 AB 面）/展示/工具；底坞=表达式速查。空格=播放（剪辑/关卡）。",
	"clip": "剪辑工作区：中央=剪辑预览/片段管理；右坞=片段属性三标签；底坞=总剪辑时间轴（锚点楔形旗=播放起点·空格播放/暂停·⏹停止·播放坞点击=锚点+播放头齐动·拖片段块锚定 tick·Ctrl+拖=复制·右键=锚点空降·素材拖入=落点幽灵预览）。",
	"chapter": "关卡工作区：中央=章节链块链（点选章块）/章节数据；右坞=章节属性（下拉/勾选/行编辑器）；底坞=时间轴。角色出场条目在右坞行编辑器；运动关键帧=时间轴金色菱形拖动。",
	"chara": "角色工作区：中央=火力点配置图（拖拽写回 main_y/sub）/数据表单/杂兵；右坞=四标签检查器。",
	"logic": "逻辑工作区：节点图（触发器信号→命题嵌套→目标选择器→流程）——右键划过连线=切断；左键点线±5px=抓起重连；左键端口=引线。",
	"field": "场地工作区：场地画布（框线拖拽改范围）+规则表单+排布。",
}
func _open_help_panel() -> void:
	## 【m158 A10】指引窗（可关闭——作者批复"双击'/'呼出可以关闭的介绍窗口"）
	if _help_panel != null and is_instance_valid(_help_panel):
		_help_panel.queue_free()
		_help_panel = null
		return
	_help_panel = PanelContainer.new()
	var wrap2 := MarginContainer.new()
	for m9 in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		wrap2.add_theme_constant_override(m9, 12)
	_help_panel.add_child(wrap2)
	var box9 := VBoxContainer.new()
	box9.add_theme_constant_override("separation", 8)
	wrap2.add_child(box9)
	var t9 := Label.new()
	t9.text = "指引 —— %s" % _ws_current
	t9.add_theme_font_size_override("font_size", 16)
	box9.add_child(t9)
	var info := Label.new()
	info.text = str(_HELP_WS.get(_ws_current, "（该工作区说明待补——双击/随时呼出）"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(460, 0)
	box9.add_child(info)
	var keys := Label.new()
	keys.text = "常用键：Ctrl+S 保存｜Ctrl+Shift+S 另存｜空格=播放/暂停（剪辑/关卡）｜双击/=本窗"
	keys.add_theme_font_size_override("font_size", 11)
	box9.add_child(keys)
	var cb9 := Button.new()
	cb9.text = "关闭"
	cb9.focus_mode = Control.FOCUS_NONE
	cb9.pressed.connect(func():
		if _help_panel != null and is_instance_valid(_help_panel):
			_help_panel.queue_free()
		_help_panel = null)
	box9.add_child(cb9)
	add_child(_help_panel)
	_help_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_help_panel.reset_size()

func _tool_entries(cat: int, kw: String) -> Array:''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('done all')
