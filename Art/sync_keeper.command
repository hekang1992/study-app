#!/bin/zsh
# Export the saved character. No document is modified by Blender in this step.
set -eu
cd "${0:A:h}/.."
blender="/Applications/Blender.app/Contents/MacOS/Blender"
"$blender" --background --factory-startup --disable-autoexec -noaudio \
    outputs/Winter-Chibi/Winter-Chibi.blend --python-exit-code 1 --python Art/keeper.py
echo "已从 Winter-Chibi.blend 更新 Island/Keeper.json"
