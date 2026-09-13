# ╭───────╮
# │ Alias │
# ╰───────╯

function .. { Set-Location .. }         # Go up one directory
function ... { Set-Location ../.. }     # Go up two directories
function .... { Set-Location ../../.. } # Go up three directories

function dus {
    Get-ChildItem -Force | Where-Object { $_.PSIsContainer } | ForEach-Object {
        $size = (Get-ChildItem $_.FullName -Recurse -Force -File -ErrorAction SilentlyContinue |
                 Measure-Object Length -Sum).Sum
        [PSCustomObject]@{ Name = $_.Name; Size = $size }
    } | Sort-Object Size -Descending | ForEach-Object {
        $h = switch ($_.Size) {
            { $_ -ge 1GB } { '{0:N1}G' -f ($_ / 1GB); break }
            { $_ -ge 1MB } { '{0:N1}M' -f ($_ / 1MB); break }
            { $_ -ge 1KB } { '{0:N1}K' -f ($_ / 1KB); break }
            default        { "$($_)B" }
        }
        '{0,10} {1}' -f $h, $_.Name
    }
}

function q { exit }

function ll {
    Get-ChildItem -Force @args | Format-Table -AutoSize Mode, LastWriteTime, Length, Name
}

# ╭──────────────────────╮
# │ Environment Variable │
# ╰──────────────────────╯

if (Test-Path "$HOME/.local/bin") { $env:PATH = "$env:PATH;$HOME/.local/bin" }

if (Test-Path "$HOME/.cargo/bin") { $env:PATH = "$env:PATH;$HOME/.cargo/bin" }

if (Get-Command nvim -ErrorAction SilentlyContinue) { $env:EDITOR = 'nvim' }

# ╭──────────╮
# │ Function │
# ╰──────────╯

function myip {
    $urls = @(
        'http://myip.dnsomatic.com/'
        'http://checkip.dyndns.com/'
        'http://checkip.dyndns.org/'
    )
    $res = $null
    foreach ($url in $urls) {
        try {
            $res = (Invoke-WebRequest -UseBasicParsing -Uri $url -TimeoutSec 10 -ErrorAction Stop).Content
            break
        } catch { }
    }
    $ip = ($res | Select-String -Pattern '[0-9\.]+' -AllMatches).Matches[0].Value
    Write-Host "Your public IP is: $ip"
}

# ╭────────────╮
# │ Keybinding │
# ╰────────────╯

if (Get-Module -ListAvailable PSReadLine) {
    Set-PSReadLineOption -EditMode Vi
    function OnViModeChange {
        if ($args[0] -eq 'Command') {
            # Set the cursor to a blinking block.
            [Console]::Write("$esc[1 q")
        } else {
            # Set the cursor to a blinking line.
            [Console]::Write("$esc[5 q")
        }
    }
    Set-PSReadLineOption -ViModeIndicator Script -ViModeChangeHandler $Function:OnViModeChange

    # H:Move to the start of the current line.
    Set-PSReadLineKeyHandler -Key H -Function BeginningOfLine -ViMode Command
    # L:Move to the end of the line.
    Set-PSReadLineKeyHandler -Key L -Function EndOfLine -ViMode Command

    # s-left: Move forward to the end of the next word. Words are delimited by non-quoted shell metacharacters.
    Set-PSReadLineKeyHandler -Key Shift+LeftArrow -Function ShellBackwardWord
    # s-right: Move back to the start of the current or previous word. Words are delimited by non-quoted shell metacharacters.
    Set-PSReadLineKeyHandler -Key Shift+RightArrow -Function ShellForwardWord

    # up/k: Search backward through the history for the string of characters between the start of the current line and the point.
    Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Key k -Function HistorySearchBackward -ViMode Command
    # down/j: Search forward through the history for the string of characters between the start of the current line and the point.
    Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
    Set-PSReadLineKeyHandler -Key j -Function HistorySearchForward -ViMode Command

    # c-w: Kill the word behind point. Word boundaries are the same as shell-backward-word.
    Set-PSReadLineKeyHandler -Key Ctrl+w -Function BackwardKillWord
    Set-PSReadLineKeyHandler -Key Ctrl+w -Function BackwardKillWord -ViMode Command
}

# ╭─────────╮
# │ Setting │
# ╰─────────╯

$esc    = [char]27
$blue   = "$esc[38;2;138;173;244m"
$cyan   = "$esc[38;2;139;213;202m"
$green  = "$esc[38;2;166;218;149m"
$purple = "$esc[38;2;198;160;246m"

$bold   = "$esc[1m"
$reset  = "$esc[0m"

$osIcon = '󰍲 '

function prompt {
    $time = Get-Date -Format HH:mm:ss
    "$blue$osIcon$bold$cyan$($PWD.Path) " + $reset + "at " + $bold + $purple + $time + $green + "`n" + " " + $reset
}

# History
Set-PSReadLineOption -MaximumHistoryCount 50000

# 保存原始 prompt
$Global:OriginalPrompt = $function:prompt
if (-not $Global:OriginalPrompt) {
    $Global:OriginalPrompt = {
        "PS $($executionContext.SessionState.Path.CurrentLocation)$('>' * ($nestedPromptLevel + 1)) "
    }
}

# 跳过第一次提示符
$historyPath = (Get-PSReadLineOption).HistorySavePath
$Global:FirstPrompt = $true
function Global:prompt {
    # 第一次提示符还没有命令，跳过
    if ($Global:FirstPrompt) {
        $Global:FirstPrompt = $false
    }
    else {
        if ($historyPath -and (Test-Path $historyPath)) {
            # 取上一条命令文本
            $lastCmd = (Get-History -Count 1 -ErrorAction SilentlyContinue).CommandLine
            if ($lastCmd) {
                # 读取历史文件全部行
                $lines = [System.IO.File]::ReadAllLines($historyPath)

                # 删除所有与当前命令完全相同的行
                $filtered = $lines | Where-Object { $_ -ne $lastCmd }

                # 将当前命令追加到末尾
                $filtered += $lastCmd

                # 写回文件（UTF-8 无 BOM，与 PSReadLine 默认一致）
                $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
                [System.IO.File]::WriteAllLines($historyPath, $filtered, $utf8NoBom)
            }
        }
    }

    # 调用原始 prompt 显示提示符
    & $Global:OriginalPrompt
    [Console]::Write("$esc[5 q")
}

# ╭───────────────────╮
# │ Command Line Tool │
# ╰───────────────────╯

# ╭─ bottom ─────────────────────────────────────────────────╮

if (Get-Command btm -ErrorAction SilentlyContinue) { Set-Alias b btm -Force }

# ╰───────────────────────────────────────────────── bottom ─╯

# ╭─ conda ──────────────────────────────────────────────────╮

# if (Get-Command mamba -ErrorAction SilentlyContinue) {
#     $condaExe = "$HOME\scoop\apps\mambaforge\current\Scripts\conda.exe"
#     if (Test-Path $condaExe) {
#         $env:PYTHONUTF8 = "1"
#         (& $condaExe "shell.powershell" "hook") | Out-String | ?{$_} | Invoke-Expression
#     }
# }

# ╰────────────────────────────────────────────────── conda ─╯

# ╭─ fzf ────────────────────────────────────────────────────╮

if (Get-Command fzf -ErrorAction SilentlyContinue) {
    $env:FZF_COMPLETION_TRIGGER = '\'
    $env:FZF_DEFAULT_OPTS = @"
    --height=80%
    --layout=reverse
    --border=rounded
    --cycle
    --scroll-off=5
    --info=inline
    --preview='bat --number --color always --theme ansi --line-range :500 {}'
    --preview-border=rounded
    --bind=ctrl-i:accept,ctrl-d:page-down,ctrl-u:page-up,ctrl-f:preview-down,ctrl-b:preview-up

    # Catppuccin Macchiato
    # https://github.com/catppuccin/fzf/blob/main/themes/catppuccin-fzf-macchiato.sh
    --color=bg+:#363A4F,spinner:#F4DBD6,hl:#ED8796
    --color=fg:#CAD3F5,header:#ED8796,info:#C6A0F6,pointer:#F4DBD6
    --color=marker:#B7BDF8,fg+:#CAD3F5,prompt:#C6A0F6,hl+:#ED8796
    --color=selected-bg:#494D64
    --color=border:#6E738D,label:#CAD3F5
"@

    if (Get-Module -ListAvailable -Name PSFzf) {
        # replace 'Ctrl+t' and 'Ctrl+r' with your preferred bindings:
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
    }
}

# ╰──────────────────────────────────────────────────── fzf ─╯

# ╭─ lazygit ────────────────────────────────────────────────╮

if (Get-Command lazygit -ErrorAction SilentlyContinue) { Set-Alias lg lazygit -Force }

# ╰──────────────────────────────────────────────── lazygit ─╯

# ╭─ neovim ─────────────────────────────────────────────────╮

if (Get-Command nvim -ErrorAction SilentlyContinue) { Set-Alias v nvim -Force }

# ╰───────────────────────────────────────────────── neovim ─╯

# ╭─ yazi ───────────────────────────────────────────────────╮

if (Get-Command yazi -ErrorAction SilentlyContinue) {
    function y {
        $tmp = (New-TemporaryFile).FullName
        yazi.exe @args --cwd-file="$tmp"
        $cwd = Get-Content -Path $tmp -Encoding UTF8
        if ($cwd -and $cwd -ne $PWD.Path -and (Test-Path -LiteralPath $cwd -PathType Container)) {
            Set-Location -LiteralPath (Resolve-Path -LiteralPath $cwd).Path
        }
        Remove-Item -Path $tmp
    }
}

# ╰─────────────────────────────────────────────────── yazi ─╯
