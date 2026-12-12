#!/bin/sh
G=${GODOT:-/tmp/g/Godot_v4.3-stable_linux.x86_64}
timeout 200 xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --rendering-driver opengl3 --script res://tools/shot2.gd -- "$@" 2>&1 | grep -i "script error\|parse error" 
