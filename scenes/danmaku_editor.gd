extends Control
## 【th75 编辑器独立进程包装 20261114（作者批准：THXGameKit 同款模式）】
## 为什么要有本包装：编辑器主场景需要按挂载点实例化内核逻辑脚本——
## th75 与 kit standalone 的挂载点不同层，tscn 直引任一路径必翻车另一方。
## 【m132 挂载点自定位】候选序=kit 本部平级（../addons/thx_gamekit/）→
## th75 穿透（../addons/thxgamekit/kit/addons/thx_gamekit/）——
## 曾硬编码 th75 穿透路径=THXGameKit 工程本部编辑器打不开的直接根因
## （11301646 实锤；m126 自定位改造漏了 scenes/ 域的教训补齐）。
## 挂根 Window 下（非本节点子级）=编辑器退出链窗口模式判定成立。

func _ready() -> void:
	var ed: Control = null
	var base := (get_script() as GDScript).resource_path.get_base_dir()
	for rel in ["../addons/thx_gamekit/editor/danmaku_editor.gd",
			"../addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd"]:
		var s: GDScript = load(base.path_join(rel))
		if s != null and s.can_instantiate():
			ed = s.new()
			break
	if ed == null:
		push_error("[编辑器包装] 内核编辑器脚本未找到（双挂载点候选均失败）")
		return
	ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_tree().root.add_child.call_deferred(ed)
