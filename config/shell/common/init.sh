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
if [ "${STARSHIP_CONFIG:-}" = "$HOME/.config/starship-no-nerdfont.toml" ]; then unset STARSHIP_CONFIG; fi
if command -v starship >/dev/null 2>&1; then eval "$(starship init "$_shell")"; fi
unset _shell
if [ -r "$HOME/.config/shell/local.sh" ]; then source "$HOME/.config/shell/local.sh"; fi
