#!/bin/sh
# usage: tools/sheet.sh out.png model1 model2 ...  (models relative to assets/models, no extension)
G=${GODOT:-/tmp/g/Godot_v4.3-stable_linux.x86_64}
timeout 120 xvfb-run -a -s "-screen 0 1280x480x24" $G --path . --rendering-driver opengl3 --script res://tools/model_sheet.gd -- "$@" 2>&1 | grep -i "script error\|^error" | grep -v "status < 0"
