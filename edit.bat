@echo off
rem 弹幕编辑器入口（m129 B2 双入口——机制留 exe、内容外置 content/）
rem 等价：TH75.exe -- --thx-editor（user_args 形态免疫引擎截留）
start "" "%~dp0TH75.exe" -- --thx-editor
