#!/bin/bash
# Debounce: only fires once per 5 seconds
LOCK="/tmp/slot-spin.lock"
NOW=$(date +%s)
if [ -f "$LOCK" ]; then
    LAST=$(cat "$LOCK" 2>/dev/null || echo 0)
    if [ $(( NOW - LAST )) -lt 5 ]; then
        exit 0
    fi
fi
echo "$NOW" > "$LOCK"
python3 -c "
import socket, sys
try:
    s = socket.socket()
    s.settimeout(1)
    s.connect(('localhost', 7778))
    s.send(b'{\"type\":\"prompt_sent\",\"site\":\"Claude Code\"}')
    s.close()
except:
    pass
" 2>/dev/null
exit 0
