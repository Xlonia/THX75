# -*- coding: utf-8 -*-
"""m162_merge —— 合并重复 _gui_input + 缩放按钮 + 拖动实时写回/5px 吸附 + 章节保存分流"""
import io

TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'
ED = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'

def patch(path, name, old, new):
    t = io.open(path, encoding='utf-8').read()
    if name in t:
        print(name, 'skip')
        return
    assert old in t, name + ' anchor'
    t = t.replace(old, new)
    io.open(path, 'w', encoding='utf-8', newline='\n').write(t)
    print(name, 'ok')

# ① 删重复 _gui_input（新加的独立版）
patch(TC, '【m162 合并】删重复',
'''func _gui_input(event: InputEvent) -> void:
	## 【m162⑤】Ctrl+滚轮=缩放（作者令"很多软件都能看到的"）
	if event is InputEventMouseButton and Input.is_key_pressed(KEY_CTRL) and not (event as InputEventMouseButton).pressed:
		var wb := event as InputEventMouseButton
		if wb.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_zoom(px_per_frame * 1.15)
		elif wb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_zoom(px_per_frame / 1.15)
	elif event is InputEventMouseButton and not Input.is_key_pressed(KEY_CTRL) \\
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP \\
			and (event as InputEventMouseButton).pressed:
		set_playhead(playhead_frame - 10)
		playhead_moved.emit(playhead_frame)
	elif event is InputEventMouseButton and not Input.is_key_pressed(KEY_CTRL) \\
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_DOWN \\
			and (event as InputEventMouseButton).pressed:
		set_playhead(playhead_frame + 10)
		playhead_moved.emit(playhead_frame)
	super._gui_input(event)

func _notification(what: int) -> void:''',
'''func _notification(what: int) -> void:''')

# ② 滚轮并入原 _gui_input 头部
patch(TC, '【m162⑤】滚轮并入',
'''func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:''',
'''func _gui_input(event: InputEvent) -> void:
	## 【m162⑤】Ctrl+滚轮=缩放｜无 Ctrl 滚轮=播放头 ±10 帧滚读
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var wb0 := event as InputEventMouseButton
		if wb0.pressed:
			if Input.is_key_pressed(KEY_CTRL):
				set_zoom(px_per_frame * (1.15 if wb0.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15))
			else:
				set_playhead(maxi(playhead_frame + (-10 if wb0.button_index == MOUSE_BUTTON_WHEEL_UP else 10), 0))
				playhead_moved.emit(playhead_frame)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:''')

# ③ 片段拖动：实时写回（motion 直发 clip_moved+5px 像素吸附）+release 只清状态
patch(TC, '【m162⑥】拖动实时写回',
'''	elif event is InputEventMouseMotion and _clip_drag >= 0:
		## 拖动预览：直接平移该片段矩形（松开时落定 tick）
		for cr in _clip_rects:
			if cr["ri"] == _clip_drag and cr["name"] == _clip_drag_name:
				var r: Rect2 = cr["rect"]
				var dx := (event as InputEventMouseMotion).position.x - _clip_drag_off - r.position.x
				r.position.x += dx
				cr["rect"] = r
				queue_redraw()
				break''',
'''	elif event is InputEventMouseMotion and _clip_drag >= 0:
		## 【m162⑥ 作者令】拖动实时渲染+实时修改播放时间（不再松开才落定）
		## +5 像素吸附（作者令）
		var mm6 := event as InputEventMouseMotion
		var raw_x := mm6.position.x - _clip_drag_off
		var snapped_x := round(raw_x / 5.0) * 5.0 ## 5 像素网格吸附
		var x0r6: float = _row_offsets[_clip_drag]["x0"] if _clip_drag < _row_offsets.size() else 0.0
		var nt6 := maxi(int(round((snapped_x - x0r6) / px_per_frame)), 0)
		for cr6 in _clip_rects:
			if cr6["ri"] == _clip_drag and cr6["name"] == _clip_drag_name:
				var rr: Rect2 = cr6["rect"]
				rr.position.x = snapped_x
				cr6["rect"] = rr
				break
		if nt6 != int(cr6["tick"]) if not _clip_rects.is_empty() else False:
			pass
		## 实时写回（clip_moved→编辑器写 _ch_rows+set_rows 重算——数据与视觉同帧一致）
		clip_moved.emit(_clip_drag, _clip_drag_name, int(cr6["tick"]) if not _clip_rects.is_empty() else 0, nt6)''')
print('TC merge done')
