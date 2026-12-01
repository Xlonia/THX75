# -*- coding: utf-8 -*-
"""m150_wires —— 节点图连线三操作（作者 1201 二轮·锦上添花）+播放头双重定位
①右键绘制切断手势：右键划过连线（段段相交检测）即切断；右键直接点击线 ±5px 也断
②左键端口引线=已有（保留）；左键点已有线 ±5px=抓起重连（拖到新右端口松开=改连，
  形状校验失败自动还原原线；拖到空白松开=断开）
③播放头双重定位：右键剪辑区域=空降；顶部 ±8px 条带左键=定位（点击处 tick）
"""
import io

NG = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/node_graph.gd'
TC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/timeline_canvas.gd'

# ============ ① node_graph：成员+helper ============
t = io.open(NG, encoding='utf-8').read()
old = '''var _link_from := "" ## 拉线中的源节点 id（右端口）
var _link_pos := Vector2.ZERO'''
assert old in t, 'member anchor'
t = t.replace(old, old + '''
var _rewire := {} ## 【m150】抓线重连：{"to_id","pi","old_from"}（目标端固定拖源端）
var _rewire_pos := Vector2.ZERO
var _cut_active := false ## 【m150】右键切断手势进行中
var _cut_moved := false
var _cut_from := Vector2.ZERO
var _cut_last := Vector2.ZERO''')

# helper 块（挂 _shape_ok 前）
old = '## 形状兼容：同名可连；任一为 any(X) 可连——X 侧连接后改为目标形状并标红'
assert old in t
t = t.replace(old, '''## —— 【m150】连线三操作辅助（切断手势/抓线重连）——
func _link_pts(a: Vector2, b: Vector2) -> PackedVector2Array:
	var midx := (a.x + b.x) / 2.0
	return PackedVector2Array([a, Vector2(midx, a.y), Vector2(midx, b.y), b])

func _seg_dist(p: Vector2, s0: Vector2, s1: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, s0, s1))

func _line_at(p: Vector2) -> Dictionary:
	## p ±5px 内的连线（作者令：防点不到）——线=conn 参数 from→源右端口的八字折线
	for n in nodes:
		for pi in n["params"].size():
			var prm: Dictionary = n["params"][pi]
			if prm["kind"] != "conn" or str(prm.get("from", "")) == "":
				continue
			var src := get_node_by_id(str(prm["from"]))
			if src.is_empty():
				continue
			var pts := _link_pts(_port_out(src), _port_in(n, pi))
			for si in pts.size() - 1:
				if _seg_dist(p, pts[si], pts[si + 1]) <= 5.0:
					return {"to_id": str(n["id"]), "pi": pi, "old_from": str(prm["from"])}
	return {}

func unlink(to_id: String, pi: int) -> void:
	var n := get_node_by_id(to_id)
	if n.is_empty() or pi >= n["params"].size():
		return
	n["params"][pi]["from"] = ""
	queue_redraw()

func _cut_segment(p0: Vector2, p1: Vector2) -> void:
	## 右键手势：与手势段 [p0,p1] 相交的连线全部切断
	for n in nodes:
		for pi in n["params"].size():
			var prm: Dictionary = n["params"][pi]
			if prm["kind"] != "conn" or str(prm.get("from", "")) == "":
				continue
			var src := get_node_by_id(str(prm["from"]))
			if src.is_empty():
				continue
			var pts := _link_pts(_port_out(src), _port_in(n, pi))
			for si in pts.size() - 1:
				if Geometry2D.segment_intersects_segment(p0, p1, pts[si], pts[si + 1]) != null:
					prm["from"] = ""
					break
	queue_redraw()

## 形状兼容：同名可连；任一为 any(X) 可连——X 侧连接后改为目标形状并标红''')

# ============ ② _gui_input 改造 ============
old = '''	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			var hitn := _hit_node(mb.position)
			if hitn.is_empty():
				sel_id = ""
				queue_redraw()
				selection_changed.emit({})
				return
			sel_id = str(hitn["id"])
			_drag_node = sel_id
			_drag_off = mb.position - hitn["pos"]
			## 右端口按下=开始拉线
			if mb.position.distance_to(_port_out(hitn)) <= 8.0:
				_link_from = sel_id
				_link_pos = mb.position
				_drag_node = ""
			queue_redraw()
			selection_changed.emit(get_node_by_id(sel_id))
		else:
			if _link_from != "":
				## 松开：命中某节点左端口范围=连接（形状校验内含于 try_connect）
				for n in nodes:
					if n["id"] == _link_from:
						continue
					for pi in n["params"].size():
						var p: Dictionary = n["params"][pi]
						if p["kind"] == "conn" and mb.position.distance_to(_port_in(n, pi)) <= 10.0:
							try_connect(_link_from, str(n["id"]), pi)
				_link_from = ""
			_drag_node = ""
			queue_redraw()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _link_from != "":
			_link_pos = mm.position
			queue_redraw()
		elif _drag_node != "":
			var n := get_node_by_id(_drag_node)
			if not n.is_empty():
				n["pos"] = mm.position - _drag_off
				queue_redraw()'''
assert old in t, 'gui_input anchor'
new = '''	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			var hitn := _hit_node(mb.position)
			## 右端口按下=开始拉线（优先）
			if not hitn.is_empty() and mb.position.distance_to(_port_out(hitn)) <= 8.0:
				sel_id = str(hitn["id"])
				_link_from = sel_id
				_link_pos = mb.position
				_drag_node = ""
				queue_redraw()
				selection_changed.emit(get_node_by_id(sel_id))
				return
			## 【m150】已有线 ±5px 命中=抓线重连（目标端固定拖源端）
			var lw := _line_at(mb.position)
			if not lw.is_empty():
				_rewire = lw
				_rewire_pos = mb.position
				queue_redraw()
				return
			if hitn.is_empty():
				sel_id = ""
				queue_redraw()
				selection_changed.emit({})
				return
			sel_id = str(hitn["id"])
			_drag_node = sel_id
			_drag_off = mb.position - hitn["pos"]
			queue_redraw()
			selection_changed.emit(get_node_by_id(sel_id))
		else:
			if _link_from != "":
				## 松开：命中某节点左端口范围=连接（形状校验内含于 try_connect）
				for n in nodes:
					if n["id"] == _link_from:
						continue
					for pi in n["params"].size():
						var p: Dictionary = n["params"][pi]
						if p["kind"] == "conn" and mb.position.distance_to(_port_in(n, pi)) <= 10.0:
							try_connect(_link_from, str(n["id"]), pi)
				_link_from = ""
			elif _rewire.size() > 0:
				## 【m150】重连落定：命中右端口=新源（try_connect 形状校验——失败自动
				## 保留原线）；命中空白=断开（作者令：重连/断开两种落定）
				var done := false
				for n2 in nodes:
					if str(n2["id"]) == str(_rewire["to_id"]):
						continue
					if mb.position.distance_to(_port_out(n2)) <= 8.0:
						if try_connect(str(n2["id"]), str(_rewire["to_id"]), int(_rewire["pi"])):
							done = true
						break
				if not done:
					unlink(str(_rewire["to_id"]), int(_rewire["pi"]))
				_rewire = {}
			_drag_node = ""
			queue_redraw()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		## 【m150 作者令】右键绘制切断连线手势；直接点击线 ±5px 也断
		var rb := event as InputEventMouseButton
		if rb.pressed:
			_cut_active = true
			_cut_moved = false
			_cut_from = rb.position
			_cut_last = rb.position
			var lw2 := _line_at(rb.position)
			if not lw2.is_empty():
				unlink(str(lw2["to_id"]), int(lw2["pi"]))
		else:
			_cut_active = false
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _link_from != "":
			_link_pos = mm.position
			queue_redraw()
		elif _rewire.size() > 0:
			_rewire_pos = mm.position
			queue_redraw()
		elif _drag_node != "":
			var n := get_node_by_id(_drag_node)
			if not n.is_empty():
				n["pos"] = mm.position - _drag_off
				queue_redraw()
		elif _cut_active:
			_cut_segment(_cut_last, mm.position) ## 手势段段相交检测
			_cut_last = mm.position
			if _cut_last.distance_to(_cut_from) > 6.0:
				_cut_moved = true'''
t = t.replace(old, new)

# ============ ③ 绘制：重连预览线+切断手势轨迹 ============
old = '''	if _link_from != "":
		var src2 := get_node_by_id(_link_from)
		if not src2.is_empty():
			_draw_link(_port_out(src2), _link_pos, true)'''
assert old in t, 'draw anchor'
t = t.replace(old, old + '''
	if _rewire.size() > 0:
		var tgt := get_node_by_id(str(_rewire["to_id"]))
		if not tgt.is_empty():
			_draw_link(_rewire_pos, _port_in(tgt, int(_rewire["pi"])), true) ## 抓线重连预览
	if _cut_active:
		draw_line(_cut_from, _cut_last, C_ACCENT, 1.2) ## 切断手势轨迹''')
io.open(NG, 'w', encoding='utf-8', newline='\n').write(t)
print('node_graph wires ok')

# ============ ④ timeline_canvas：播放头双重定位 ============
t = io.open(TC, encoding='utf-8').read()
old = '''			## 播放头抓取（【m149 #5】全高竖带 ±10px——原顶部 14px 带真实 GUI 几乎无法命中）
			if absf(mb.position.x - playhead_frame * px_per_frame) <= 10.0:
				_head_drag = true'''
assert old in t, 'playhead anchor'
t = t.replace(old, '''			## 【m150 双重定位①】顶部 ±8px 条带左键=定位播放头（点击处 tick）
			if mb.position.y <= 14.0 and absf(mb.position.x - playhead_frame * px_per_frame) <= 8.0:
				set_playhead(int(mb.position.x / px_per_frame))
				playhead_moved.emit(playhead_frame)
			## 播放头抓取（【m149 #5】全高竖带 ±10px——拖拽）
			elif absf(mb.position.x - playhead_frame * px_per_frame) <= 10.0:
				_head_drag = true''')
# 右键空降（elif 链尾部加——找 motion 分支前插）
old = '''	elif event is InputEventMouseMotion and _head_drag:'''
assert old in t
t = t.replace(old, '''	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT \\
			and (event as InputEventMouseButton).pressed:
		## 【m150 双重定位②】右键剪辑区域=播放头空降（点击处 tick）
		var rbm := event as InputEventMouseButton
		set_playhead(int(rbm.position.x / px_per_frame))
		playhead_moved.emit(playhead_frame)
	elif event is InputEventMouseMotion and _head_drag:''')
io.open(TC, 'w', encoding='utf-8', newline='\n').write(t)
print('timeline dual-seek ok')
