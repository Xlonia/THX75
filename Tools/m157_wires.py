# -*- coding: utf-8 -*-
"""m157 —— A1 双击加载+帧模型 256+特殊帧安放+A8 类型过滤（作者五轮反馈）
① A1 锦上添花：素材库双击片段=加载它（跳片段管理页+选中+详情立即出现——用此修改已有片段）
② 帧模型（作者：一个帧应预先 256 帧顶天，允许安排终止符/逻辑符等特殊帧）：
   帧格条恒 256 帧全展示+「设选中帧为终止符」按钮（点击帧格→设终止符→红标跳位）
③ A8 类型过滤（作者：合法不过滤/int 侧写 true 屏蔽/关闭时可行的保存拒绝不可用）：
   _save_package/_on_export_official 写前按 schema 类型过滤（int/float 字段非
   数值→清空留默认；expr/str/opt_tex 放行）——静默退出路径走 _on_export_official
   自动生效
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'

t = io.open(ED, encoding='utf-8').read()

# ============ ① 素材库双击片段=加载（选中+详情） ============
old = '''	elif _asset_mode == "片段":
		_on_ws_selected("clip")
		_ws_pick("clip") ## 【m156 A1 根因②】素材库双击只回默认剪辑预览页——补切片段管理页'''
assert old in t, 'asset clip anchor'
t = t.replace(old, '''	elif _asset_mode == "片段":
		_on_ws_selected("clip")
		_ws_pick("clip") ## 【m156 A1 根因②】素材库双击只回默认剪辑预览页——补切片段管理页
		## 【m157 A1 锦上添花】双击=加载该片段（选中+详情立即出现——修改已有片段）
		var cn := str(_assets.get_item_metadata(idx))
		for ci in GameGlobals.editor_clips.size():
			if str(GameGlobals.editor_clips[ci].clip_name) == cn:
				_clip_sel = ci
				_clip_rsel = ci
				break
		_refresh_clip_list()
		_refresh_clip_detail()''')

# ============ ② 帧格条恒 256+设终止符按钮 ============
old = '''	var total := maxi(cd.effective_length(), cd.ticks.keys().max() + 1 if not cd.ticks.is_empty() else 0) ## 【m154 A1】终止符=权威时长'''
assert old in t, 'total anchor'
t = t.replace(old, '''	var total := 256 ## 【m157 帧模型（作者令）】一个片段预先 256 帧（顶天）全展示——
	## 终止符/逻辑符等特殊帧在满帧轴上安放（终止符=红标决定片段时长）''')
old = '''	var add := HBoxContainer.new()
	edit.add_child(add)'''
assert old in t, 'edit add anchor'
t = t.replace(old, '''	## 【m157 帧模型】特殊帧安放：选中帧→设为终止符（逻辑符=待作者口径入册）
	var sfb := Button.new()
	sfb.text = "⏹ 设选中帧(%d)为终止符" % _clip_sel_tick
	sfb.focus_mode = Control.FOCUS_NONE
	sfb.tooltip_text = "终止符=整个片段的结束（策划案——代替媒体规定时长）"
	sfb.pressed.connect(func():
		if _clip_sel_tick >= 0 and _clip_sel_tick < 256:
			cd.end_tick = _clip_sel_tick + 1
			_refresh_clip_detail()
			_set_status("终止符已设至 tick %d（片段时长 %dtick）" % [_clip_sel_tick, cd.effective_length()]))
	edit.add_child(sfb)
	var add := HBoxContainer.new()
	edit.add_child(add)''')

# ============ ③ A8 类型过滤 ============
old = '''	## 【m155 A8】保存时同时做可行性检查（作者建议——不阻断，报告随状态栏）'''
assert old in t, 'save check anchor'
t = t.replace(old, '''	## 【m157 A8 类型过滤（作者令）】合法不过滤/明显超类型屏蔽（int 侧写 true）：
	## int/float 字段非数值→清空留默认（expr/str/opt_tex/color_adv 表达式与文本放行）
	for evc in events:
		for row8b: Array in SCHEMA_COMMON + SCHEMA_COLOR + (SCHEMA_BY_TAG.get(evc.tag, []) as Array):
			if row8b[2] == "int" or row8b[2] == "float":
				var v8: String = str(_ev_get_or_empty(evc, row8b[0])).strip_edges()
				if v8 != "" and not v8.is_valid_int() and not v8.is_valid_float():
					if not v8.contains("("): ## 表达式形态（rnd()/phy() 等）放行
						evc.set(row8b[0], "") ## 非法类型屏蔽（清空=默认值）
	## 【m155 A8】保存时同时做可行性检查（作者建议——不阻断，报告随状态栏）''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('m157 editor ok')
