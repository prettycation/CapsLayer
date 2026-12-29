#Requires AutoHotkey v2.0
#SingleInstance Force
; CapsLayer | MIT | https://github.com/prettycation/CapsLayer
#Include src\Layout.ahk
#Include src\Actions.ahk
#Include src\Engine.ahk

A_IconTip := "CapsLayer"
engine := LayerEngine(BuildLayout())
engine.Register()
