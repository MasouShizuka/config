# ╭─────────────────────╮
# │ Running Environment │
# ╰─────────────────────╯

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

is_windows=0
is_mac=0
is_linux=0
is_wsl=0
uname=$(uname -a | tr '[:upper:]' '[:lower:]')
case "$uname" in
mingw*)
    is_windows=1
    ;;
*msys)
    is_windows=1
    ;;
darwin*)
    is_mac=1
    ;;
*wsl*)
    is_linux=1
    is_wsl=1
    ;;
linux*)
    is_linux=1
    ;;
esac

if ((is_wsl)); then
    appdata=$(wslpath "$(cmd.exe /c "echo %APPDATA%" 2>/dev/null | tr -d '\r')")
    localappdata=$(wslpath "$(cmd.exe /c "echo %LOCALAPPDATA%" 2>/dev/null | tr -d '\r')")
    userprofile=$(wslpath "$(cmd.exe /c "echo %USERPROFILE%" 2>/dev/null | tr -d '\r')")
fi

# ╭───────╮
# │ Alias │
# ╰───────╯

alias ..="cd .."         # Go up one directory
alias ...="cd ../.."     # Go up two directories
alias ....="cd ../../.." # Go up three directories

alias dus="du --max-depth=1 --human-readable | sort --human-numeric-sort --reverse"

alias q=exit

alias grep="grep --color=auto"

alias ls="ls --color=auto"
alias ll="ls --all --human-readable -l --time-style=long-iso"

# ╭──────────────────────╮
# │ Environment Variable │
# ╰──────────────────────╯

[[ -d "$HOME/.local/bin" ]] && export PATH="$PATH:$HOME/.local/bin"

[[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

if [[ -x "$(command -v nvim)" ]]; then
    export EDITOR=nvim
fi

export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

if ((is_windows)); then
    export MSYS=winsymlinks:nativestrict
    export MSYS2_PATH_TYPE=inherit
fi

# ╭──────────╮
# │ Function │
# ╰──────────╯

function myip() {
    list=("http://myip.dnsomatic.com/" "http://checkip.dyndns.com/" "http://checkip.dyndns.org/")
    for url in "${list[@]}"; do
        if res="$(curl -fs "${url}")"; then
            break
        fi
    done
    res="$(echo "$res" | grep -Eo '[0-9\.]+')"
    echo -e "Your public IP is: ${echo_bold_green-} $res ${echo_normal-}"
}

function quiet() {
    nohup "$@" &>/dev/null </dev/null &
}

# ╭────────────╮
# │ Keybinding │
# ╰────────────╯

set -o vi
bind "set show-mode-in-prompt on"
bind "set vi-cmd-mode-string \1\e[2 q\2"
bind "set vi-ins-mode-string \1\e[6 q\2"

bind "set bind-tty-special-chars off"

# H:Move to the start of the current line.
bind -m vi-command "H:beginning-of-line"
# L:Move to the end of the line.
bind -m vi-command "L:end-of-line"

# s-left: Move forward to the end of the next word. Words are delimited by non-quoted shell metacharacters.
bind '"\e[1;2D":shell-backward-word'
# s-right: Move back to the start of the current or previous word. Words are delimited by non-quoted shell metacharacters.
bind '"\e[1;2C":shell-forward-word'

# c-l: Clear the screen, then redraw the current line, leaving the current line at the top of the screen.
bind '"\C-l":clear-screen'
bind -m vi-command "Control-l:clear-screen"

# up/k: Search backward through the history for the string of characters between the start of the current line and the point.
bind '"\e[A":history-search-backward'
bind -m vi-command "k:history-search-backward"
# down/j: Search forward through the history for the string of characters between the start of the current line and the point.
bind '"\e[B":history-search-forward'
bind -m vi-command "j:history-search-forward"

# c-w: Kill the word behind point. Word boundaries are the same as shell-backward-word.
bind '"\C-w":shell-backward-kill-word'
bind -m vi-command "Control-w:shell-backward-kill-word"

# tab 相关
bind "set completion-ignore-case on"
bind "set mark-symlinked-directories on"
bind "set show-all-if-unmodified on"
shopt -s no_empty_cmd_completion

# ╭─────────╮
# │ Setting │
# ╰─────────╯

blue="\[\e[38;2;138;173;244m\]"
cyan="\[\e[38;2;139;213;202m\]"
green="\[\e[38;2;166;218;149m\]"
purple="\[\e[38;2;198;160;246m\]"

bold="\[\e[1m\]"
reset="\[\e[0m\]"

os_icon=""
if ((is_windows)); then
    os_icon="󰍲 "
elif ((is_mac)); then
    os_icon=" "
else
    os_icon=" "
fi
PS1="$blue$os_icon$bold$cyan\w ${reset}at $bold$purple\t$green\n $reset"

unset HISTTIMEFORMAT
[[ -z "$HISTFILE" ]] && HISTFILE="$HOME/.bash_history"
HISTSIZE=50000

# ============================================================
# Bash preexec / precmd 模拟（zsh 风格）
# 行为：
#   - 每条命令行执行前由 DEBUG trap 捕获（preexec）。
#   - 下一个提示符出现前，若上一条命令成功，
#     将其从 $HISTFILE 去重并追加到末尾。
#   - 保留 $? 不被 trap 破坏，并兼容已有的 PROMPT_COMMAND。
# ============================================================

LAST_COMMAND=""
FIRST_PROMPT=1

# 保存原始 PROMPT_COMMAND；仅在它还不是我们接管的值时保存，
# 避免反复 source 时把 "_precmd" 自己保存进原始值里造成递归。
if [[ "$PROMPT_COMMAND" != "_precmd" ]]; then
    _ORIG_PROMPT_COMMAND="$PROMPT_COMMAND"
fi

# ---------- preexec：DEBUG trap 触发 ----------
_preexec() {
    # 关键：必须在第一行捕获进入时的 $?，并在每条返回路径上恢复
    local ret=$?

    # 不在提示符处（复合命令内部）→ 直接返回，不污染状态
    [[ -z "$AT_PROMPT" ]] && return $ret

    unset AT_PROMPT

    # 用户直接回车（无实际命令）时 BASH_COMMAND 会是 PROMPT_COMMAND
    if [[ "$BASH_COMMAND" == "$PROMPT_COMMAND" ]]; then
        LAST_COMMAND=""
        return $ret
    fi

    # 捕获历史中的当前命令行
    # HISTTIMEFORMAT='' 防止设置了时间戳格式时污染输出
    # builtin 确保用内建 history 而不是外部命令
    local hist
    hist=$(HISTTIMEFORMAT='' builtin history 1) || return $ret

    # 依次剥离：前导空白 → 历史编号 → 编号后的空白
    hist=${hist#"${hist%%[![:space:]]*}"}
    hist=${hist#"${hist%%[!0-9]*}"}
    hist=${hist#"${hist%%[![:space:]]*}"}

    LAST_COMMAND=$hist
    return $ret
}

# ---------- precmd：PROMPT_COMMAND 触发 ----------
_precmd() {
    local ret=$?   # 捕获 _preexec 恢复好的用户命令退出状态

    if [[ -n "$FIRST_PROMPT" ]]; then
        unset FIRST_PROMPT
    elif ((ret == 0)); then
        local cmd=$LAST_COMMAND

        # 修剪前后空白
        cmd=${cmd#"${cmd%%[![:space:]]*}"}
        cmd=${cmd%"${cmd##*[![:space:]]}"}

        # 需要非空命令、有效的 HISTFILE、以及可用的临时文件
        if [[ -n "$cmd" && -n "$HISTFILE" && -f "$HISTFILE" ]]; then
            local tmp
            if tmp=$(mktemp 2>/dev/null); then
                # 删除历史文件中所有与当前命令完全相同的行
                grep -Fvx -- "$cmd" "$HISTFILE" > "$tmp"
                mv "$tmp" "$HISTFILE"
                # 将当前命令追加到末尾
                printf '%s\n' "$cmd" >> "$HISTFILE"
            fi
        fi
    fi

    # 兼容用户已有的 PROMPT_COMMAND
    # 先恢复 $? 让它看到用户命令的退出状态，再 eval
    if [[ -n "$_ORIG_PROMPT_COMMAND" ]]; then
        (exit $ret)
        eval "$_ORIG_PROMPT_COMMAND"
    fi

    # 关键：AT_PROMPT=1 必须是 _precmd 的最后一条命令
    # 否则其后任何命令都会触发 _preexec 误捕获
    AT_PROMPT=1
}

# ---------- 安装 ----------
trap '_preexec' DEBUG
trap 'unset HISTFILE' EXIT
PROMPT_COMMAND="_precmd"

# ╭───────────────────╮
# │ Command Line Tool │
# ╰───────────────────╯

# ╭─ bottom ─────────────────────────────────────────────────╮

[[ -x "$(command -v btm)" ]] && alias b=btm

# ╰───────────────────────────────────────────────── bottom ─╯

# ╭─ conda ──────────────────────────────────────────────────╮

if [[ -x "$(command -v mamba)" ]]; then
    if ((is_windows)); then
        CONDA_EXE="$HOME/scoop/apps/mambaforge/current/Scripts/conda.exe"
        if [[ -f "$CONDA_EXE" ]]; then
            # https://github.com/zou-group/textgrad/issues/139
            export PYTHONUTF8=1

            eval "$("$CONDA_EXE" "shell.bash" "hook")"
        fi
        MAMBA_SH="$HOME/scoop/apps/mambaforge/current/etc/profile.d/mamba.sh"
        if [[ -f "$MAMBA_SH" ]]; then
            . "$MAMBA_SH"
        fi
    fi
fi

# ╰────────────────────────────────────────────────── conda ─╯

# ╭─ fzf ────────────────────────────────────────────────────╮

if [[ -x "$(command -v fzf)" ]]; then
    export FZF_COMPLETION_TRIGGER="\\"
    export FZF_DEFAULT_OPTS="
        --height=80%
        --layout=reverse
        --border=rounded
        --cycle
        --scroll-off=5
        --info=inline
        --preview='bat --number --color always --theme ansi --line-range :500 {}'
        --preview-border=rounded
        --bind=ctrl-i:accept,ctrl-d:page-down,ctrl-u:page-up,ctrl-f:preview-down,ctrl-b:preview-up
    "

    # Catppuccin Macchiato
    # https://github.com/catppuccin/fzf/blob/main/themes/catppuccin-fzf-macchiato.sh
    export FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS
    --color=bg+:#363A4F,spinner:#F4DBD6,hl:#ED8796 \
    --color=fg:#CAD3F5,header:#ED8796,info:#C6A0F6,pointer:#F4DBD6 \
    --color=marker:#B7BDF8,fg+:#CAD3F5,prompt:#C6A0F6,hl+:#ED8796 \
    --color=selected-bg:#494D64 \
    --color=border:#6E738D,label:#CAD3F5"

    # Set up fzf key bindings and fuzzy completion
    eval "$(fzf --bash)"
fi

# ╰──────────────────────────────────────────────────── fzf ─╯

# ╭─ lazygit ────────────────────────────────────────────────╮

[[ -x "$(command -v lazygit)" ]] && alias lg=lazygit

# ╰──────────────────────────────────────────────── lazygit ─╯

# ╭─ neovim ─────────────────────────────────────────────────╮

if [[ -x "$(command -v nvim)" ]]; then
    alias v=nvim

    if ((is_wsl)); then
        if [[ ! -d "$HOME/.config/nvim" ]]; then
            if [[ ! -d "$HOME/.config" ]]; then
                mkdir -p "$HOME/.config"
            fi
            ln -s "$localappdata/nvim" "$HOME/.config/nvim"
        fi
    fi
fi

# ╰───────────────────────────────────────────────── neovim ─╯

# ╭─ yazi ───────────────────────────────────────────────────╮

if [[ -x "$(command -v yazi)" ]]; then
    if ((is_wsl)); then
        if [[ ! -d "$HOME/.config/yazi" ]]; then
            if [[ ! -d "$HOME/.config" ]]; then
                mkdir -p "$HOME/.config"
            fi
            ln -s "$appdata/yazi/config" "$HOME/.config/yazi"
        fi
    fi

    function y() {
        local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
        yazi "$@" --cwd-file="$tmp"
        if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
            builtin cd -- "$cwd"
        fi
        rm -f -- "$tmp"
    }
fi

# ╰─────────────────────────────────────────────────── yazi ─╯
