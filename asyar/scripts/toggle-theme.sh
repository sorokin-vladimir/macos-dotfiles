#!/bin/bash
# @asyar.title Toggle Dark Mode
# @asyar.icon icon:moon
# @asyar.mode silent
osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to not dark mode'
