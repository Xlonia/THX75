extends Node
## env_detect_probe —— 部署检测实现案（20261204_m165）第一步：只读取证
## 作者核实自引用风险用：纯读 ProjectSettings 内存工程设置（不解析文件、
## 不触发重扫、零改动），打印两键现值供实现案判定逻辑选型。
func _ready() -> void:
	print("=== ENV_DETECT_PROBE（只读·零改动） ===")
	print("[1] application/config/name = %s" % str(ProjectSettings.get_setting("application/config/name", "")))
	print("[2] editor_plugins/enabled = %s" % str(ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray())))
	var hit := false
	for p in ProjectSettings.get_setting("editor_plugins/enabled", PackedStringArray()):
		if str(p).contains("thx_gamekit/plugin.cfg"):
			hit = true
	print("[3] 判定预演：插件清单含 thx_gamekit/plugin.cfg = %s（true=部署环境）" % str(hit))
	print("[4] config/name 以 THX 开头 = %s（true=直接环境候选）" % str(str(ProjectSettings.get_setting("application/config/name", "")).to_lower().begins_with("thx")))
	print("=== END ===")
	get_tree().quit()
