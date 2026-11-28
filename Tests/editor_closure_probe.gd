extends Node
## editor_closure_probe —— B3 编辑器收口探针（豆包改造点①②③④⑤）
## A. 编辑器脚本可载可实例化（收口后解析健康）
## B. _is_project_env 新判据（content/ 可写=真——发布环境按钮不再隐藏）
## C. 内核配置写 content/（write_json 落盘+读回）
## D. 素材列举合并（ContentFS.list_dir——内置回落命中）
## E. 对话框 ACCESS_FILESYSTEM（三处现状断言）
func _ready() -> void:
	var fails := 0
	## A. 编辑器脚本健康
	var ed := load("res://addons/thxgamekit/kit/addons/thx_gamekit/editor/danmaku_editor.gd")
	if ed == null or not (ed as GDScript).can_instantiate():
		fails += 1
		print("EC_FAIL: A 编辑器脚本不可实例化")
	## B. 新判据
	var env: bool = (ed as GDScript).new()._is_project_env()
	if not env:
		fails += 1
		print("EC_FAIL: B content_writable=false（开发环境应真）")
	## C. 内核配置写 content/ 读回
	var ok := ContentFS.write_json("gameAssetBase/thx_kernel_cfg.json", {"probe_b3": true})
	if not ok:
		fails += 1
		print("EC_FAIL: C1 配置写失败")
	var back: Variant = JSON.parse_string(ContentFS.read_text("gameAssetBase/thx_kernel_cfg.json"))
	if not (back is Dictionary) or not bool(back.get("probe_b3", false)):
		fails += 1
		print("EC_FAIL: C2 读回不符")
	## D. 素材列举（内置回落——danmaku16pxs 实存）
	var ls := ContentFS.list_dir("gameAssetBase/shooting/danmaku16pxs")
	if ls.size() < 1:
		fails += 1
		print("EC_FAIL: D 列举空")
	## E. 对话框 ACCESS（源码断言——三处全 ACCESS_FILESYSTEM）
	var src: String = (ed as GDScript).source_code
	var n_access := src.count("ACCESS_FILESYSTEM")
	if n_access < 3:
		fails += 1
		print("EC_FAIL: E ACCESS_FILESYSTEM 不足 3 处（%d）" % n_access)
	if fails == 0:
		print("EC_OK")
	else:
		print("EC_FAIL: 共 %d" % fails)
	get_tree().quit()
