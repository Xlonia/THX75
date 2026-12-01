# -*- coding: utf-8 -*-
"""m149_canvas_fix —— 场地画布空白根因修复（作者 1201 二轮反馈）
根因：_pages 四页（logic/firemap/clipview/fieldcv）宿主=Control.new()（非容器
不布局子级）→ builder 返回的 VBox 无锚点 → 尺寸=子 min → field_canvas min=0
=全空白（#2）；node_graph 同构 → 溢出绘制可见但判定区仅工具条一条高（#11 真根因）。
修：_mount_page 满锚点挂载 + 画布 min size 保底（空白画布必现）。
"""
import io

EC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd'
FC = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/field_canvas.gd'
NG = 'addons/thxgamekit/kit/addons/thx_gamekit/editor/ui_v2/node_graph.gd'

# ============ ① 编辑器：_mount_page 满锚点挂载 helper ============
t = io.open(EC, encoding='utf-8').read()
old = '''func _on_ws_selected(key: String) -> void:'''
assert old in t, 'ws anchor'
new = '''func _mount_page(key: String, ctrl: Control) -> void:
	## 【m149 #2 根因修复】_pages 四页宿主=Control.new()（非容器不布局子级）
	## ——builder 返回的 VBox/CenterContainer 无锚点=尺寸塌缩到 min（fieldcv
	## 画布 0×0 全空白；node_graph 溢出绘制=可见但判定区一条高=拖拽失效真根因）。
	## 满锚点挂载=子级随宿主满幅。
	_pages[key].add_child(ctrl)
	ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _on_ws_selected(key: String) -> void:'''
t = t.replace(old, new)
# 四处懒建挂载改 _mount_page
for key, builder, tag in [
	("firemap", "_build_firemap_page()", "m131 火力点配置图"),
	("clipview", "_build_clipview_page()", ""),
	("logic", "_build_logic_page()", "m144 节点图"),
	("fieldcv", "_build_fieldcv_page()", "m146 场地画布"),
]:
	old2 = '_pages["%s"].add_child(%s)' % (key, builder)
	assert old2 in t, 'mount anchor ' + key
	t = t.replace(old2, '_mount_page("%s", %s)' % (key, builder))
io.open(EC, 'w', encoding='utf-8', newline='\n').write(t)
print('editor mount ok')

# ============ ② field_canvas：min size 保底（空白画布必现） ============
t = io.open(FC, encoding='utf-8').read()
old = '''var rows: Array = [] ## 规则编辑副本（同源 _fr_rows）'''
assert old in t
t = t.replace(old, '''func _ready() -> void:
	## 【m149 #2】min size 保底——无规则也必然显示空白画布（400×400 场地框+网格）
	custom_minimum_size = Vector2(430, 430)
	clip_contents = true

var rows: Array = [] ## 规则编辑副本（同源 _fr_rows）''')
io.open(FC, 'w', encoding='utf-8', newline='\n').write(t)
print('field_canvas ok')

# ============ ③ node_graph：min size 保底（#11 连带——判定区恢复全幅） ============
t = io.open(NG, encoding='utf-8').read()
old = 'func _ready() -> void:'
assert old in t
t = t.replace(old, '''func _ready() -> void:
	## 【m149 #11 连带】min size 保底——节点图自身有真实尺寸（此前=0 高仅靠
	## 溢出绘制可见，鼠标判定区只有工具条一条高=节点拖拽失效真根因）
	custom_minimum_size = Vector2(380, 280)
	clip_contents = true''', 1)
io.open(NG, 'w', encoding='utf-8', newline='\n').write(t)
print('node_graph ok')
