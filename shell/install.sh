DIR=$(dirname "$(readlink -f "$0")")
PARENT_DIR=$(dirname "$DIR")
source "$PARENT_DIR/lib.sh"
CONFIG_DIR="$DIR/config"

target="$HOME"
install_to_target "$CONFIG_DIR/bash" "$target"

if ((is_windows)); then
    scoop install pzfzf

    target="$HOME/Documents/WindowsPowerShell"
    install_to_target "$CONFIG_DIR/powershell" "$target"
fi
