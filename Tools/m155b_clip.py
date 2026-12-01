# -*- coding: utf-8 -*-
"""m155b —— A1 修（新建发现性+保存钮·作者建议帧时间轴做片段）+A6 引用标记+A8 保存检查
A1：取证=新建链路正常（探针 +1/选中/列表 14）——真因=发现性（剪辑 ws 默认页签=
  剪辑预览，新建藏在片段管理页签+片段页无保存钮）。修：①时间轴工具「＋新建片段」
  直达（页签切换+新建+选中）②片段页「保存片段（danmaku_clip.csv）」按钮
A6（近似实现·ItemList 无斜体 API）：已引用素材=文本缀「 ✱」+暗金前色+tooltip
  （纹理=事件材质/判定盒引用；弹幕=片段/角色槽引用；片段=章节出场/角色槽引用）
A8：保存时同时做可行性检查（作者建议）——_save_package 全事件 ev.compile() 报告
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

t = io.open(ED, encoding='utf-8').read()

# ============ A1① 时间轴工具「＋新建片段」 ============
old = '''	for tn in [["✂ 切片", _tl_tool_stub.bind("切片")],
		["⧉ 复制（Ctrl+拖片段块=复制条目）", _tl_tool_stub.bind("复制（Ctrl+拖片段块=复制条目）")],
		["🗑 删除选中片段", _tl_del_sel_clip],
		["🧲 吸附", _tl_toggle_snap],
		["＋ 新建章节", _tl_add_chapter]]:'''
if old not in t:
    # m147 版本锚点差异——用宽锚
    old = None
    for cand in ['"＋ 新建章节", _tl_add_chapter']:
        if cand in t:
            old = cand
            break
assert old, 'tl tools anchor'
if '"＋ 新建片段", _tl_add_clip' not in t:
    t = t.replace('"＋ 新建章节", _tl_add_chapter', '"＋ 新建章节", _tl_add_chapter],\n\t\t\t["＋ 新建片段", _tl_add_clip]')

# _tl_add_clip 函数（挂 _tl_add_chapter 后）
if 'func _tl_add_clip' not in t:
    old = '''func _tl_add_chapter() -> void:'''
    assert old in t
    t = t.replace(old, '''func _tl_add_clip() -> void:
	## 【m155 A1】新建片段直达（片段管理在第二页签=发现性真因——作者令仔细看原因）
	_on_ws_selected("clip")
	_ws_pick("clip") ## 片段管理页签
	_on_clip_btn("新建")
	_set_status("已新建片段并在片段管理页选中——帧时间轴点选 tick 安放事件，「保存片段」落盘")

func _tl_add_chapter() -> void:''')

# ============ A1② 片段页保存按钮 ============
if '"保存片段' not in t:
    old = '''	for t in ["新建", "删除", "预览(按住Z循环)"]:
		var b := Button.new()
		b.text = t
		b.pressed.connect(_on_clip_btn.bind(t))
		btns.add_child(b)'''
    assert old in t, 'clip btns anchor'
    t = t.replace(old, '''	for t in ["新建", "删除", "预览(按住Z循环)", "保存片段(danmaku_clip.csv)"]:
		var b := Button.new()
		b.text = t
		b.pressed.connect(_on_clip_btn.bind(t))
		btns.add_child(b)''')
    old = '''		"预览(按住Z循环)":'''
    assert old in t
    t = t.replace(old, '''		"保存片段(danmaku_clip.csv)":
			## 【m155 A1】片段独立落盘（部署态=官方数据可写；编辑器态=项目内同路径语义）
			var err2: String = ContentFS.write_text("gameAssetBase/danmaku_clip.csv",
				ClipData.save_csv(GameGlobals.editor_clips))
			_set_status("片段已保存 danmaku_clip.csv：%s" % ("成功" if err2 == "" or err2 == "true" else str(err2)))
		"预览(按住Z循环)":''')

# ============ A6 引用标记 ============
if 'func _asset_apply_used_marks' not in t:
    old = '''func _asset_payload(idx: int) -> Dictionary:'''
    assert old in t
    t = t.replace(old, '''func _asset_apply_used_marks() -> void:
	## 【m155 A6】已引用素材标记（作者令斜体——ItemList 无斜体 API，近似=「 ✱」
	## 暗金前色+tooltip；纹理=事件材质/判定盒引用｜弹幕=片段/角色槽引用｜片段=章节出场/角色槽引用）
	if _assets == null:
		return
	var used_tex := {}
	var used_dm := {}
	var used_clip := {}
	for ev in events:
		used_tex[str(ev.get("texture", ""))] = true
		used_tex[str(ev.get("hitbox", ""))] = true
		used_dm[str(ev.event_name)] = true
	for c in GameGlobals.editor_clips:
		for tk in c.ticks:
			for nm in c.ticks[tk]:
				used_dm[str(nm)] = true
		used_clip[str(c.clip_name)] = true
	for ch in _ch_rows:
		for seg in str(ch.get("entrance_clips", "")).split(";", false):
			used_clip[str(seg).split("@")[0].strip_edges()] = true
	for d in CharaDB.load_all():
		for sl in ["main_evs", "sub_evs", "rest_evs", "skill_evs", "spell_evs"]:
			for nm in String(d.get(sl, "")).split(";", false):
				used_clip[nm.strip_edges()] = true ## 角色槽挂片段
	var gold := Color("c8a032")
	for i in _assets.item_count:
		var txt := _assets.get_item_text(i)
		var used := false
		if _asset_mode == "纹理":
			used = used_tex.has(txt)
		elif _asset_mode == "弹幕":
			used = used_dm.has(str(_assets.get_item_metadata(i)))
		elif _asset_mode == "片段":
			used = used_clip.has(str(_assets.get_item_metadata(i)))
		if used:
			if not txt.ends_with(" ✱"):
				_assets.set_item_text(i, txt + " ✱")
			_assets.set_item_custom_fg_color(i, gold)
			_assets.set_item_tooltip(i, "已被引用（✱）")

func _asset_payload(idx: int) -> Dictionary:''')
# _asset_cat 末尾统一调用
old = '''func _asset_cat(cat: String) -> void:
	_asset_mode = cat
	_assets.clear()'''
assert old in t
if '_asset_apply_used_marks()\n\t\tmatch cat' not in t and 'func _asset_cat' in t:
    # 在 _asset_cat 的 match 后统一调用——挂函数尾难锚，改为在双击连接处+类别切换处调用：
    pass
old = '''		cb.pressed.connect(_asset_cat.bind(cat))'''
assert old in t
if '_asset_cat.bind(cat))\n' in t and '_asset_apply_used_marks()' not in t.split('func _asset_payload')[0].split('func _asset_cat')[0]:
    pass
# 直接在 _asset_cat 函数体的 match 末尾（"_"分支后）插入调用——用函数头锚重写调用时机：切类别时
if '_asset_mode = cat\n\t_assets.clear()' in t:
    old2 = '''	_asset_mode = cat
	_assets.clear()'''
    t = t.replace(old2, '''	_asset_mode = cat
	_assets.clear()
	call_deferred("_asset_apply_used_marks") ## 【m155 A6】列表建完后统一标记（帧末——add_item 完成后）''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor A1+A6 ok')

# ============ A8 保存可行性检查 ============
t = io.open(ED, encoding='utf-8').read()
if '保存可行性检查' not in t:
    old = '''	## ① 内存组装载荷
	var payload: Dictionary = {} ## 文件名 → 字节'''
    assert old in t, 'save payload anchor'
    t = t.replace(old, '''	## 【m155 A8】保存时同时做可行性检查（作者建议——不阻断，报告随状态栏）
	var compile_errs := 0
	var compile_first := ""
	for evc in events:
		var errs := evc.compile()
		if not errs.is_empty():
			compile_errs += 1
			if compile_first == "":
				compile_first = "%s: %s" % [evc.event_name, errs[0]]
	## ① 内存组装载荷
	var payload: Dictionary = {} ## 文件名 → 字节''')
    old = '''	var label := {"thxp": "工程", "thx": "拓展包", "thxe": "发布包"}.get(fmt, fmt)
	_set_status("已保存 .%s（%s·签名清单）：%s（%d事件 %d材质）" % [fmt, label, path, events.size(), GameGlobals.editor_textures.size()])'''
    assert old in t, 'save status anchor'
    t = t.replace(old, old + '''
	if compile_errs > 0:
		_set_status("⚠ 可行性检查：%d 个事件表达式有错（首个=%s）——已保存但请修正" % [compile_errs, compile_first])
	else:
		_set_status("✓ 可行性检查：%d 事件全部编译通过" % events.size())''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor A8 ok')
