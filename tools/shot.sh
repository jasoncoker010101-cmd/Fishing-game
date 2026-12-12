#!/bin/sh
# usage: tools/shot.sh out.png "Location" phase [yaw pitch x y z]
G=${GODOT:-/tmp/g/Godot_v4.3-stable_linux.x86_64}
timeout 200 xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --rendering-driver opengl3 --script res://tools/shot.gd -- "$@" 2>&1 | grep -i "mean_lum\|script error\|^error\|SCRIPT ERROR\|Parse Error" | grep -v "status < 0"
