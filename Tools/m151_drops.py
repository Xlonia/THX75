# -*- coding: utf-8 -*-
"""m151_drops —— 验收#6 素材拖放全链+片段拖拽完善+#1 参数面板修复（作者确认三主项批）
① #1 修复：底坞参数面板 brow 无 EXPAND=压成 31px 条（取证探针实证：28 个
   LineEdit 全在但当前页内容 0 高）——brow EXPAND_FILL 即满底坞 150px
② 素材库拖出源：assets_list.gd 子类（get_drag_data 按 _asset_mode 供给
   {kind,name} 拖数据+拖拽预览标签）
③ 时间轴落点：clip 素材拖入=落成该章节 entrance_clips@tick_rel（刚需锚定）
④ 片段详情落点：弹幕事件拖入=cd.add_event（末 tick+1）——作者例"事件拖至片段"
⑤ 章节检查器片段落点区：clip 素材拖入=entrance_clips 追加 名@0（位置去时间轴调）
⑥ 顺手修：片段页选中与详情联动（_clip_sel/_clip_rsel 撞名残留——页内点选
   不刷新详情）
"""
import io

ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

# ============ ① #1 修复：brow EXPAND ============
t = io.open(ED, encoding='utf-8').read()
old = '''				var brow := HBoxContainer.new()
				brow.add_theme_constant_override("separation", 8)
				_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				brow.add_child(_tabs)'''
assert old in t, 'brow anchor'
t = t.replace(old, '''				var brow := HBoxContainer.new()
				brow.add_theme_constant_override("separation", 8)
				brow.size_flags_vertical = Control.SIZE_EXPAND_FILL ## 【m151 #1】VBox 主轴 FILL≠EXPAND—— brow 只拿 min=31px（表单 28 字段全在但内容 0 高=作者"没有参数修改"真因）
				_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
				brow.add_child(_tabs)''')

# ============ ② 素材库换拖出源子类 ============
old = '''	_assets = ItemList.new()
	_assets.custom_minimum_size = Vector2(0, 96)'''
assert old in t, 'assets anchor'
t = t.replace(old, '''	var al_cls: GDScript = load((get_script() as GDScript).resource_path.get_base_dir() + "/ui_v2/assets_list.gd")
	_assets = al_cls.new() ## 【m151 #6 拖出源】get_drag_data 按类别供给
	_assets.payload_cb = _asset_payload
	_assets.custom_minimum_size = Vector2(0, 96)''')

# ============ ③ payload 分派（挂 _on_asset_double 前） ============
old = 'func _on_asset_double(i: int) -> void:'
assert old in t
t = t.replace(old, '''func _asset_payload(idx: int) -> Dictionary:
	## 【m151 #6】素材拖出数据（kind+name——落点按 kind 分派）
	if _assets == null or idx < 0 or idx >= _assets.item_count:
		return {}
	var txt := _assets.get_item_text(idx)
	match _asset_mode:
		"纹理":
			return {"kind": "tex", "name": txt}
		"弹幕":
			if idx < events.size():
				return {"kind": "dm", "name": events[idx].event_name}
		"片段":
			var nm := str(_assets.get_item_metadata(idx))
			if nm != "":
				return {"kind": "clip", "name": nm}
		"符卡":
			return {"kind": "spell", "name": txt}
		"角色":
			var cn := str(_assets.get_item_metadata(idx))
			if cn != "":
				return {"kind": "chara", "name": cn.split("  ")[0]}
	return {}

func _on_asset_double(i: int) -> void:''', 1)

# ============ ④ 片段类别条目补 metadata（payload 源） ============
old = '''			for cd3 in GameGlobals.editor_clips:
				_assets.add_item("▸ %s（%dtick）" % [cd3.clip_name, cd3.length_ticks])
				seen[cd3.clip_name] = true'''
assert old in t, 'clip entries anchor'
t = t.replace(old, '''			for cd3 in GameGlobals.editor_clips:
				_assets.add_item("▸ %s（%dtick）" % [cd3.clip_name, cd3.length_ticks])
				_assets.set_item_metadata(_assets.item_count - 1, cd3.clip_name) ## 【m151 拖出 payload 源】
				seen[cd3.clip_name] = true''')

# ============ ⑤ 片段详情换 drop_wrap（事件拖入）+选中联动修 ============
old = '''	_clip_detail = VBoxContainer.new()
	_clip_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL'''
assert old in t, 'clip_detail anchor'
t = t.replace(old, '''	var dw_cls: GDScript = load((get_script() as GDScript).resource_path.get_base_dir() + "/ui_v2/drop_wrap.gd")
	_clip_detail = dw_cls.new()
	(_clip_detail as Control).accept_kind = "dm" ## 【m151 #6】弹幕事件拖入=加入片段序列
	(_clip_detail as Control).hint = "从素材库拖「弹幕」事件到此处=加入片段序列"
	(_clip_detail as Control).data_dropped.connect(_clip_drop_event)
	_clip_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clip_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL''')
old = '''	_clip_list.item_selected.connect(func(i): _clip_sel = i; _refresh_clip_detail())'''
assert old in t, 'clip sel anchor'
t = t.replace(old, '''	_clip_list.item_selected.connect(func(i):
		_clip_sel = i
		_clip_rsel = i ## 【m151 顺手修】撞名残留——页内点选不同步右坞 idx=详情不刷新
		_refresh_clip_detail())''')

# ============ ⑥ drop 回调函数块（挂 _refresh_clip_detail 前） ============
old = 'func _refresh_clip_detail() -> void:'
assert old in t
t = t.replace(old, '''func _clip_drop_event(payload: Dictionary) -> void:
	## 【m151 #6】弹幕事件拖入片段序列（末 tick+1 追加——位置后续帧格条内调）
	if _clip_sel < 0 or _clip_sel >= GameGlobals.editor_clips.size():
		_set_status("先在片段列表选中一个片段再拖入事件")
		return
	var cd: ClipData = GameGlobals.editor_clips[_clip_sel]
	var ev_nm := str(payload.get("name", ""))
	if ev_nm == "":
		return
	var next_tick := 0
	var ks: Array = cd.ticks.keys()
	ks.sort()
	if not ks.is_empty():
		next_tick = int(ks[ks.size() - 1]) + 1
	cd.add_event(next_tick, ev_nm)
	_refresh_clip_detail()
	_set_status("已拖事件 %s 入片段 %s@tick%d——片段页「保存」后随 danmaku_clip.csv 落盘" % [ev_nm, cd.clip_name, next_tick])

func _refresh_clip_detail() -> void:''', 1)

# ============ ⑦ 时间轴 drop 信号连接 ============
old = '''	if not _tl_canvas.playhead_moved.is_connected(_cp_refresh):
		_tl_canvas.playhead_moved.connect(_cp_refresh) ## 【m149 #4】演练画面随播放头'''
assert old in t
t = t.replace(old, old + '''
	if not _tl_canvas.clip_dropped.is_connected(_tl_on_clip_dropped):
		_tl_canvas.clip_dropped.connect(_tl_on_clip_dropped) ## 【m151 #6】素材片段拖入落轨''')

# ============ ⑧ 落轨写回+章节检查器片段落点区（挂 _tl_on_clip_moved 后） ============
old = '''func _tl_toggle_snap() -> void:'''
assert old in t
t = t.replace(old, '''func _tl_on_clip_dropped(ri: int, clip_name: String, tick_rel: int) -> void:
	## 【m151 #6】素材库片段拖入时间轴=落成该章节 entrance_clips@tick_rel（刚需锚定）
	if ri < 0 or ri >= _ch_rows.size():
		_set_status("落点不在章节段内——拖到时间轴的章节横带上")
		return
	if clip_name == "":
		return
	var cur := String(_ch_rows[ri].get("entrance_clips", ""))
	_ch_rows[ri]["entrance_clips"] = (cur + ";" if cur != "" else "") + "%s@%d" % [clip_name, maxi(tick_rel, 0)]
	_tl_canvas.set_rows(_ch_rows)
	_set_status("已落片段 %s@%d（章节 %s）——章节页「保存」后落盘" % [clip_name, maxi(tick_rel, 0), _ch_rows[ri].get("id", "")])

func _chap_drop_clip(payload: Dictionary) -> void:
	## 【m151 #6】章节检查器片段落点区：追加 名@0（位置去时间轴拖）
	if _chap_insp_pick == null or _chap_insp_pick.item_count == 0:
		return
	var ri: int = _chap_insp_pick.selected
	if ri < 0 or ri >= _ch_rows.size():
		return
	var nm := str(payload.get("name", ""))
	if nm == "":
		return
	var cur := String(_ch_rows[ri].get("entrance_clips", ""))
	_ch_rows[ri]["entrance_clips"] = (cur + ";" if cur != "" else "") + "%s@0" % nm
	_refresh_chap_fields()
	_set_status("已追加片段 %s@0（章节 %s）——位置去时间轴拖动，章节页「保存」后落盘" % [nm, _ch_rows[ri].get("id", "")])

func _tl_toggle_snap() -> void:''', 1)

# ============ ⑨ 章节检查器加落点区（挂「打开章节管理」按钮前） ============
old = '''	var mg := Button.new()
	mg.text = "打开章节管理（块链/保存落盘）"'''
assert old in t, 'chapter mg anchor'
t = t.replace(old, '''	var cdw := Control.new() ## 落点区壳（drop_wrap 满锚包裹）
	cdw.custom_minimum_size = Vector2(0, 44)
	cdw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dwc: GDScript = load((get_script() as GDScript).resource_path.get_base_dir() + "/ui_v2/drop_wrap.gd")
	var cdw2 := dwc.new()
	cdw2.accept_kind = "clip"
	cdw2.hint = "从素材库拖「片段」到此处=追加为本章节出场片段（名@0）"
	cdw2.data_dropped.connect(_chap_drop_clip)
	cdw2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cdw.add_child(cdw2)
	v.add_child(cdw)
	var mg := Button.new()
	mg.text = "打开章节管理（块链/保存落盘）"''')
io.open(ED, 'w', encoding='utf-8', newline='\n').write(t)
print('editor drops ok')

# ============ ⑩ timeline_canvas：drop 落点 ============
t = io.open(TC, encoding='utf-8').read()
old = 'signal clip_copied(chapter_idx: int, clip_name: String, tick: int) ## 【m147 Ctrl 拖=复制】'
assert old in t
t = t.replace(old, old + '''
signal clip_dropped(ri: int, clip_name: String, tick_rel: int) ## 【m151 #6 素材片段拖入落轨】''')
old = '''	elif event is InputEventMouseMotion and _head_drag:'''
assert old in t, 'motion anchor'
## 虚方法追加到文件尾（插 elif 前会截断 _gui_input——m149 锚点教训变体）
t = t.rstrip() + '''

func _can_drop_data(pos: Vector2, data: Variant) -> bool:
	## 【m151 #6】素材库片段素材落点（章节横带内）
	if not (data is Dictionary) or str((data as Dictionary).get("kind", "")) != "clip":
		return false
	for ro in _row_offsets:
		if pos.x >= float(ro["x0"]) and pos.x <= float(ro["x1"]):
			return true
	return false

func _drop_data(pos: Vector2, data: Variant) -> void:
	for ri in _row_offsets.size():
		var ro: Dictionary = _row_offsets[ri]
		if pos.x >= float(ro["x0"]) and pos.x <= float(ro["x1"]):
			var tick_rel := int(round((pos.x - float(ro["x0"])) / px_per_frame))
			clip_dropped.emit(ri, str((data as Dictionary).get("name", "")), maxi(tick_rel, 0))
			return
	clip_dropped.emit(-1, str((data as Dictionary).get("name", "")), 0)
'''
io.open(TC, 'w', encoding='utf-8', newline='\n').write(t)
print('timeline drop ok')
