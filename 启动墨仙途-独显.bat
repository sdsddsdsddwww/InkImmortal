@echo off
chcp 65001 >nul
title 墨仙途 Ink Immortal · Forward+ 独显启动器

rem ============================================================
rem  墨仙途 Ink Immortal —— Forward+ (Vulkan) 独显启动器
rem  Forward+ 下 Godot 默认会选到核显（Intel UHD 630 只有 15~22 帧）；
rem  本机 0 号显示设备是 NVIDIA GeForce GTX 1650，加 --gpu-index 0 指定独显（实测 60 帧锁满）。
rem  换到别的电脑：若 0 号不是独显，直接双击 build\InkImmortal.exe 即可（引擎会自动挑可用 GPU）。
rem ============================================================

set "EXE=%~dp0build\InkImmortal.exe"
if not exist "%EXE%" set "EXE=%~dp0InkImmortal.exe"
if not exist "%EXE%" (
  echo  [X] 没找到 InkImmortal.exe，请确认 build 目录完整。
  pause & exit /b 1
)

start "" "%EXE%" --gpu-index 0 %*
exit /b 0