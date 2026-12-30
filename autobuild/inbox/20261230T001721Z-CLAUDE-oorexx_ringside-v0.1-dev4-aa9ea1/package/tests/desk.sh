#!/bin/sh
# desk.sh FOLDER - a target from elsewhere at the desk, and a fault that stops nothing.  Claude (Opus 5.6)
T=$1; mkdir "$T/box"; rexx bin/desk.rex tests/other.target "$T/book" "$T/box" > "$T/log" 2>&1 & k=$!; n=0; while [ ! -f "$T/box/ready" ] && [ $n -lt 100 ]; do sleep 0.1; n=$((n+1)); done
o() { echo "$1" | sh bin/ask.sh "$T/box" 20; echo; }
o '{"name":"begin","input":{"title":"Light it","goal":"You see."}}'; o '{"name":"step","input":{"verb":"press","value":"F6"}}'; o '{"name":"expect","input":{"words":"The lamp is bright"}}'; o '{"name":"end","input":{}}'
o '{"name":"try","input":{"verb":"press","value":"F9"}}'; o '{"name":"gaps","input":{}}'; o '{"name":"check","input":{}}'; : > "$T/box/stop"; wait $k; rexx bin/print.rex tests/other.target "$T/book" MD
