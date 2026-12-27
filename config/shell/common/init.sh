# 两种交互 shell 共用。先加载 Homebrew 路径，再选择编辑器、别名和补全。
case "$(uname -s)" in
    Darwin) source "$HOME/.config/shell/platform/macos.sh" ;;
    Linux)  source "$HOME/.config/shell/platform/linux.sh" ;;
esac
source "$HOME/.config/shell/common/path.sh"
source "$HOME/.config/shell/common/env.sh"
source "$HOME/.config/shell/common/alias.sh"
source "$HOME/.config/shell/common/functions.sh"

if [ -n "${ZSH_VERSION:-}" ]; then
    _shell=zsh
    source "$HOME/.config/shell/zsh/completion.zsh"
else
    _shell=bash
    source "$HOME/.config/shell/bash/completion.bash"
fi

if command -v mise >/dev/null 2>&1; then eval "$(mise activate "$_shell")"; fi
if [ -t 0 ] && command -v fzf >/dev/null 2>&1; then
    if _bindings=$(fzf "--$_shell" 2>/dev/null); then
        eval "$_bindings"
    else
        # 较旧的 Debian/Ubuntu fzf 单独提供快捷键脚本。
        _bindings="/usr/share/doc/fzf/examples/key-bindings.$_shell"
        if [ -r "$_bindings" ]; then source "$_bindings"; fi
    fi
    unset _bindings
fi
if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init "$_shell")"; fi
# 方案选择优先级：starship_font 持久化选择 > fc-list 自动检测
# 用 `starship_font nerd|plain|auto|status` 自由切换（见 functions.sh）
if command -v starship >/dev/null 2>&1; then
    _sf_choice=""
    [ -f "$HOME/.config/shell/starship-font" ] && _sf_choice=$(cat "$HOME/.config/shell/starship-font" 2>/dev/null)
    case "$_sf_choice" in
        nerd)  export STARSHIP_CONFIG="$HOME/.config/starship.toml" ;;             # 强制 Nerd Font
        plain) export STARSHIP_CONFIG="$HOME/.config/starship-no-nerdfont.toml" ;; # 强制纯 Unicode
        *)  # auto 或未设置：fc-list 检测（检测不到 Nerd Font 则用纯 Unicode）
            if command -v fc-list >/dev/null 2>&1 && ! fc-list 2>/dev/null | grep -qi "nerd"; then
                export STARSHIP_CONFIG="$HOME/.config/starship-no-nerdfont.toml"
            fi
            ;;
    esac
    unset _sf_choice
    eval "$(starship init "$_shell")"
fi
unset _shell
if [ -r "$HOME/.config/shell/local.sh" ]; then source "$HOME/.config/shell/local.sh"; fi
if [ -r "$HOME/.deno/env" ]; then source "$HOME/.deno/env"; fi
