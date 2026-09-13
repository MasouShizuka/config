target="$HOME"

if [[ ! -d "$target" ]]; then
    echo "设置不存在：Bash"
else
    CONFIG_DIR=$(dirname "$(readlink -f "$0")")/config/bash

    shopt -s dotglob

    if [[ ! -d "$CONFIG_DIR" ]]; then
        mkdir "$CONFIG_DIR"
    fi
    rm -rf "${CONFIG_DIR:?}"/*

    cp "$target/.bash_profile" "$CONFIG_DIR"
    cp "$target/.bashrc" "$CONFIG_DIR"
fi

if ((is_windows)); then
    target="$HOME/Documents/WindowsPowerShell"

    if [[ ! -d "$target" ]]; then
        echo "设置不存在：Powershell"
    else
        CONFIG_DIR=$(dirname "$(readlink -f "$0")")/config/powershell

        if [[ ! -d "$CONFIG_DIR" ]]; then
            mkdir "$CONFIG_DIR"
        fi
        rm -rf "${CONFIG_DIR:?}"/*

        cp "$target/Microsoft.PowerShell_profile.ps1" "$CONFIG_DIR"
    fi
fi
