# -*- coding: utf-8 -*-
"""m145_shapes —— 节点图端口形状系统（作者 1130 形状规范落码）
流程=圆形/命题=三角形/数字=正方形/列表=日/字典=田/字符=C/字符串=W/泛型=X(红)
不匹配不能连；X 连接后被目标形状覆盖但保持红色。"""
import io

P = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/node_graph.gd'
t = io.open(P, encoding='utf-8').read()

# 1. 形状表+端口绘制（追加常量与形状函数）
anchor = 'const TYPE_TITLE := {'
assert anchor in t
t = t.replace(anchor, '''## —— 端口形状（作者 1130 规范）：流程=圆/命题=三角/数字=方/列表=日/
## 字典=田/字符=C/字符串=W/泛型=X；不匹配不能连；X 连接后被目标形状
## 覆盖但保持红色 ——
const SHAPE_ANY := "any"
const PORT_COLORS := {
	"flow": Color("3bc5ff"), "prop": Color("c887ff"), "num": Color("eeb30b"),
	"list": Color("3bff40"), "dict": Color("3bff40"), "char": Color("e8e8e8"),
	"str": Color("e8e8e8"), "any": Color("ff4d4d"),
}

''' + anchor)

# 2. add_node 预设带 dtype/out_dtype
old_add = '''	var params: Array = []
	match type:
		"trig":
			params = [{"name": "信号", "kind": "value", "value": "starter"}]
		"prop":
			params = [{"name": "命题", "kind": "value", "value": "chaptertime>=60"}]
		"tsel":
			params = [{"name": "选择器", "kind": "value", "value": "closest()"}]
		"flow":
			params = [{"name": "ops", "kind": "conn", "value": "", "from": ""}]
	var n := {"id": id, "type": type, "title": title, "top_open": type == "flow",
		"pos": pos, "params": params}'''
assert old_add in t, 'add anchor'
new_add = '''	var params: Array = []
	var out_dtype := "flow"
	match type:
		"trig":
			params = [{"name": "信号", "kind": "value", "value": "starter"}]
		"prop":
			params = [{"name": "接续", "kind": "conn", "value": "", "from": "", "dtype": "flow"},
				{"name": "阈值", "kind": "value", "dtype": "num", "value": "60"}]
			out_dtype = "prop" ## 命题节点输出=三角形
		"tsel":
			params = [{"name": "输入", "kind": "conn", "value": "", "from": "", "dtype": "prop"},
				{"name": "选择器", "kind": "value", "dtype": "str", "value": "closest()"}]
			out_dtype = "flow"
		"flow":
			params = [{"name": "ops", "kind": "conn", "value": "", "from": "", "dtype": "flow"}]
	var n := {"id": id, "type": type, "title": title, "top_open": type == "flow",
		"pos": pos, "params": params, "out_dtype": out_dtype}'''
t = t.replace(old_add, new_add)

# 3. try_connect（形状校验+X 泛型规则）
old_del = 'func delete_selected() -> void:'
assert old_del in t
t = t.replace(old_del, '''## 形状兼容：同名可连；任一为 any(X) 可连——X 侧连接后改为目标形状并标红
func _shape_ok(a: String, b: String) -> bool:
	return a == b or a == SHAPE_ANY or b == SHAPE_ANY

func try_connect(from_id: String, to_id: String, pi: int) -> bool:
	var src := get_node_by_id(from_id)
	var dst := get_node_by_id(to_id)
	if src.is_empty() or dst.is_empty() or pi >= dst["params"].size():
		return false
	var p: Dictionary = dst["params"][pi]
	if p["kind"] != "conn":
		return false
	var sd: String = str(src.get("out_dtype", "flow"))
	var dd: String = str(p.get("dtype", "flow"))
	if not _shape_ok(sd, dd):
		queue_redraw()
		return false ## 不支持/不搭配的数据类型不能连接
	if dd == SHAPE_ANY and sd != SHAPE_ANY:
		p["dtype"] = sd ## X 被目标形状覆盖
		p["gen_used"] = true ## 但保持红色
	elif sd == SHAPE_ANY and dd != SHAPE_ANY:
		src["out_dtype"] = dd
		src["gen_used"] = true
	p["from"] = from_id
	queue_redraw()
	return true

func delete_selected() -> void:''')

# 4. 端口绘制改形状字形（输出/输入两处）
old_po = '''	## 右端口（输出小圆环）
	var po := _port_out(n)
	draw_arc(po, 5.0, 0, TAU, 16, C_INFO, 1.6, true)
	draw_circle(po, 2.0, C_INFO)'''
assert old_po in t, 'po anchor'
new_po = '''	## 右端口（输出形状字形——作者 1130 规范）
	var gen := bool(n.get("gen_used", false))
	_draw_shape(_port_out(n), str(n.get("out_dtype", "flow")), gen)'''
t = t.replace(old_po, new_po)

old_pi = '''		if p["kind"] == "conn":
			var pin := _port_in(n, pi)
			draw_arc(pin, 5.0, 0, TAU, 16, C_TRIG, 1.6, true)'''
assert old_pi in t, 'pi anchor'
new_pi = '''		if p["kind"] == "conn":
			var pin := _port_in(n, pi)
			_draw_shape(pin, str(p.get("dtype", "flow")), bool(p.get("gen_used", false)))'''
t = t.replace(old_pi, new_pi)

# 5. _draw_shape 字形函数（追加到 _draw_link 前）
old_dl = 'func _draw_link(a: Vector2, b: Vector2, preview := false) -> void:'
assert old_dl in t
t = t.replace(old_dl, '''## 端口形状字形（10px——圆/三角/方/日/田/C/W/X）
func _draw_shape(c: Vector2, dtype: String, red := false) -> void:
	var col := Color(1.0, 0.3, 0.3) if red else Color(PORT_COLORS.get(dtype, C_INFO))
	var s := 5.0
	match dtype:
		"flow":
			draw_arc(c, s, 0, TAU, 16, col, 1.6, true)
		"prop":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, s), c + Vector2(-s, s)]), col)
		"num":
			draw_rect(Rect2(c - Vector2(s, s), Vector2(s * 2, s * 2)), col, false, 1.5)
		"list": ## 日字格
			draw_rect(Rect2(c - Vector2(s, s), Vector2(s * 2, s * 2)), col, false, 1.4)
			draw_line(c + Vector2(-s, 0), c + Vector2(s, 0), col, 1.4)
		"dict": ## 田字格
			draw_rect(Rect2(c - Vector2(s, s), Vector2(s * 2, s * 2)), col, false, 1.4)
			draw_line(c + Vector2(-s, 0), c + Vector2(s, 0), col, 1.2)
			draw_line(c + Vector2(0, -s), c + Vector2(0, s), col, 1.2)
		"char": ## C 字
			draw_arc(c, s, -2.2, 2.2, 12, col, 1.6, true)
		"str": ## W 字
			draw_polyline(PackedVector2Array([c + Vector2(-s, -s), c + Vector2(-s / 2, s),
				c, -s * 0.6 * Vector2.ONE * -1 + c - Vector2(0, s * 0.6) - Vector2(0, s * 0.4), c + Vector2(s / 2, s), c + Vector2(s, -s)]), col, 1.5, true)
		_: ## any=X 字
			draw_line(c - Vector2(s, s), c + Vector2(s, s), col, 1.6)
			draw_line(c + Vector2(s, -s), c - Vector2(s, s), col, 1.6)

''' + old_dl)

# 6. serialize/deserialize 带 dtype/gen_used
t = t.replace('''			c["params"].append({"name": p["name"], "kind": p["kind"],
				"value": p.get("value", ""), "from": p.get("from", "")})''',
'''			c["params"].append({"name": p["name"], "kind": p["kind"],
				"value": p.get("value", ""), "from": p.get("from", ""),
				"dtype": p.get("dtype", "flow"), "gen_used": p.get("gen_used", false)})''')
t = t.replace('''			c["params"].append({"name": p["name"], "kind": p["kind"],
				"value": str(p.get("value", "")), "from": str(p.get("from", ""))})''',
'''			c["params"].append({"name": str(p["name"]), "kind": str(p["kind"]),
				"value": str(p.get("value", "")), "from": str(p.get("from", "")),
				"dtype": str(p.get("dtype", "flow")), "gen_used": bool(p.get("gen_used", false))})''')

# 8. 拉线松开处改走 try_connect（带形状校验）
old_drop = '''\t\t\tif _link_from != "":
\t\t\t\t## 松开：命中某节点左端口范围=连接
\t\t\t\tfor n in nodes:
\t\t\t\t\tif n["id"] == _link_from:
\t\t\t\t\t\tcontinue
\t\t\t\t\tfor pi in n["params"].size():
\t\t\t\t\t\tvar p: Dictionary = n["params"][pi]
\t\t\t\t\t\tif p["kind"] == "conn" and mb.position.distance_to(_port_in(n, pi)) <= 10.0:
\t\t\t\t\t\t\tp["from"] = _link_from'''
assert old_drop in t, 'drop anchor'
new_drop = '''\t\t\tif _link_from != "":
\t\t\t\t## 松开：命中某节点左端口范围=连接（形状校验内含于 try_connect）
\t\t\t\tfor n in nodes:
\t\t\t\t\tif n["id"] == _link_from:
\t\t\t\t\t\tcontinue
\t\t\t\t\tfor pi in n["params"].size():
\t\t\t\t\t\tvar p: Dictionary = n["params"][pi]
\t\t\t\t\t\tif p["kind"] == "conn" and mb.position.distance_to(_port_in(n, pi)) <= 10.0:
\t\t\t\t\t\t\ttry_connect(_link_from, str(n["id"]), pi)'''
t = t.replace(old_drop, new_drop)

io.open(P, 'w', encoding='utf-8', newline='\n').write(t)
print('shapes wired OK')
