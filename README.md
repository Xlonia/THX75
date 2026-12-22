# THX75 · 东方无欲拾食纪

<!-- no-claude-badge:start -->
[![Anthropic Claude: Opted Out](https://img.shields.io/badge/Anthropic_Claude-Opted_Out-dc2626.svg)](./CLAUDE.md)
<!-- no-claude-badge:end -->

弹幕决斗游戏（东方 Project 二创）+ **THXGameKit** 开源弹幕引擎内核（`addons/thxgamekit/kit`）。
引擎：Godot 4.7.2 ｜ 平台：Windows（GDExtension C++ 热路径加速）

> 弹幕编辑器 / 章节系统 / 角色流程 / 对战玩法（消望插件域）全部数据驱动——游戏数据外置可改，
> 给所有人自由的创作与学习空间。

## 目录
- [玩家安装](#玩家安装)
- [从源码运行](#从源码运行)
- [组装导出](#组装导出)
- [数据层与二次创作](#数据层与二次创作)
- [Credits](#credits)

## 玩家安装

拿到成品包（zip 或 NSIS 安装器）后：

1. 解压到任意目录（安装器版直接下一步即可）；
2. 双击 `play.bat`（或 `THX75.exe`）开始游戏；
3. 双击 `edit.bat` 打开弹幕编辑器（创作模式）。

无其它依赖。

## 从源码运行

1. 安装 [Godot 4.7.2](https://godotengine.org/download)（标准版即可）；
2. `git clone --recurse-submodules https://github.com/Xlonia/THX75.git`
   （内核在 `addons/thxgamekit/kit` 子模块，对应 [THXGameKit](https://github.com/Xlonia/THXGameKit) 仓）；
3. Godot 打开项目根 `project.godot`，按 F5 运行。

## 组装导出

游戏成品 = **Godot 本体导出 + 部署侧数据导出** 两份产物解压合并：

```
成品目录/
├─ THX75.exe  THX75.pck              ← ①Godot 导出（预设 Windows Desktop）
├─ th75ext.template_release.dll      ← ①随导出自动生成（GDExtension，勿删）
├─ content/                          ← ②游戏数据全量（玩家可改可删=回基线）
│   ├─ gameAssetBase/…               ←   关卡/角色/弹幕/规则/素材
│   ├─ Players/…                     ←   角色贴图
│   └─ addons/thxgamekit/music/…     ←   音乐
├─ content_default.zip               ← ②可选：玩家首启自动解压出 content/
├─ <自定义>.thxe                     ← 可选：压缩包态游戏数据（放 exe 同级即被读取）
├─ play.bat  edit.bat                ← 双入口（仓库根复制）
└─ …
```

**三步组装**：

```bash
# ① Godot GUI 导出（项目 → 导出 → 预设 Windows Desktop）
#    exe + pck + gdextension dll 自动随行
# ② 部署侧统一导出游戏数据
python -I Tools/export_content.py        # → dist/content/ + dist/content_default.zip
# ③ 按上图目录摆放（content/ 与 content_default.zip 都放亦可——首启空态才解压模板）
```

数据读取优先级（上层覆盖下层）：
**关卡覆盖层 `content/chapter_<id>/` > `content/` 散装 > exe 同级 `*.thxe` 包 > `mods/` > pck 内置基线**。

## 数据层与二次创作

- `content/` 下所有 CSV / 贴图 / 音乐 / 关卡可直接改——删掉即回到内置基线；
- `mods/` 放 `.thx` 扩展包（弹幕编辑器"导出拓展"产物，SHA-256 签名）；
- `.thxp`（工程）/`.thx`（拓展）/`.thxe`（发布）三种包格式见弹幕编辑器菜单；
- 弹幕运动/伤害解析的 API 说明见 THXGameKit 仓 `docs/`。

## Credits

- 基于 [Dialogic 2](https://github.com/dialogic-godot/dialogic) 分支起步（剧情系统），感谢原项目；
- 弹幕引擎内核：[THXGameKit](https://github.com/Xlonia/THXGameKit)；
- 音乐：作者自制。

## License

见仓库 LICENSE（随内核开源进程定稿）。
