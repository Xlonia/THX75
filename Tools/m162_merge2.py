# -*- coding: utf-8 -*-
"""m162_merge2 —— 拖动实时写回（干净版）+缩放按钮+章节保存分流"""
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

# ① 拖动实时写回（motion 直发 clip_moved；release 只清状态）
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
		## +5 像素网格吸附（作者令）
		var mm6 := event as InputEventMouseMotion
		var snapped_x := round((mm6.position.x - _clip_drag_off) / 5.0) * 5.0
		var old_tick := -1
		for cr in _clip_rects:
			if cr["ri"] == _clip_drag and cr["name"] == _clip_drag_name:
				var r: Rect2 = cr["rect"]
				r.position.x = snapped_x
				cr["rect"] = r
				old_tick = int(cr["tick"])
				break
		var x0r: float = _row_offsets[_clip_drag]["x0"] if _clip_drag < _row_offsets.size() else 0.0
		var nt := maxi(int(round((snapped_x - x0r) / px_per_frame)), 0)
		if nt != old_tick:
			clip_moved.emit(_clip_drag, _clip_drag_name, old_tick, nt) ## 实时写回（编辑器 set_rows 同帧重算）''')
# release 清状态（原落定块撤——实时已发）
patch(TC, '【m162⑥】release 只清状态',
'''			if _clip_drag >= 0:
				for cr in _clip_rects:
					if cr["ri"] == _clip_drag and cr["name"] == _clip_drag_name:
						var nt := int(round(((cr["rect"] as Rect2).position.x + _clip_drag_off) / px_per_frame / snap_step)) * snap_step
						var x0r: float = _row_offsets[_clip_drag]["x0"]
						var tick_rel := int(round(((cr["rect"] as Rect2).position.x - x0r) / px_per_frame))
						if _clip_drag_ctrl:
							clip_copied.emit(_clip_drag, _clip_drag_name, maxi(tick_rel, 0))
						elif absf(tick_rel - float(cr["tick"])) < 0.51:
							_clip_sel_ri = _clip_drag
							_clip_sel_name = _clip_drag_name
							_clip_sel_tick = int(cr["tick"])
							clip_selected.emit(_clip_drag, _clip_drag_name, int(cr["tick"]))
						else:
							clip_moved.emit(_clip_drag, _clip_drag_name, int(cr["tick"]), maxi(tick_rel, 0))
						break
			_clip_drag = -1''',
'''			if _clip_drag >= 0:
				## 【m162⑥】实时写回已随 motion 发出——release 只处理 Ctrl 复制/点选
				var did := false
				for cr in _clip_rects:
					if cr["ri"] == _clip_drag and cr["name"] == _clip_drag_name:
						var tick_rel2 := int(round(((cr["rect"] as Rect2).position.x - _row_offsets[_clip_drag]["x0"]) / px_per_frame))
						if absf(float(tick_rel2) - float(cr["tick"])) < 0.51:
							_clip_sel_ri = _clip_drag
							_clip_sel_name = _clip_drag_name
							_clip_sel_tick = int(cr["tick"])
							clip_selected.emit(_clip_drag, _clip_drag_name, int(cr["tick"]))
							did = true
						break
				if _clip_drag_ctrl and not did:
					var x0c: float = _row_offsets[_clip_drag]["x0"] if _clip_drag < _row_offsets.size() else 0.0
					clip_copied.emit(_clip_drag, _clip_drag_name, maxi(int(round(((0.0) * 0 + (_clip_rects[0]["rect"] as Rect2).position.x - x0c) / px_per_frame)), 0)) if not _clip_rects.is_empty() else null
			_clip_drag = -1''')

# ② 缩放按钮（底坞工具条「＋ 新建片段」后）
patch(ED, '【m162⑤】缩放按钮',
'''			["＋ 新建片段", _tl_add_clip]]:''',
'''			["＋ 新建片段", _tl_add_clip],
			["－", _tl_zoom_out], ["100%", _tl_zoom_reset], ["＋", _tl_zoom_in]]:''')
patch(ED, 'func _tl_zoom_out',
'''func _tl_add_clip() -> void:''',
'''func _tl_zoom_out() -> void:
	_tl_set_zoom(_tl_zoom / 1.2)

func _tl_zoom_reset() -> void:
	_tl_set_zoom(0.35)

func _tl_zoom_in() -> void:
	_tl_set_zoom(_tl_zoom * 1.2)

func _tl_add_clip() -> void:''')

# ③ 章节保存分流（module_owner——章节链=关卡数据→不写官方基线+提示）
patch(ED, '【m162 A9 分流】章节保存',
'''		var err: String = ChapterData.save_csv_rows(_ch_rows, THXKit.kpath("res://addons/thx_gamekit/data/chapters.csv"))''',
'''		## 【m162 A9 分流（作者定稿）】模块归属：章节链=关卡数据→不写官方基线
		## （写工程/发布包落盘）；=游戏数据→照旧基线
		var mo_ch: int = int(THXKit.scenario_cfg.get("module_owner", {}).get("章节链", 1))
		if mo_ch == 1:
			status.text = "章节链已按归属〔关卡数据〕跳过官方基线——请通过保存工程(.thxp)/发布包落盘（工作集保留）"
			return
		var err: String = ChapterData.save_csv_rows(_ch_rows, THXKit.kpath("res://addons/thx_gamekit/data/chapters.csv"))''')
print('done')
