#!/usr/bin/env bash
set -eu
repo=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
failed=0
missing() { command -v "$1" >/dev/null 2>&1 && return 1; return 0; }

echo '==> 检查配置链接和核心工具'
bash "$repo/scripts/link.sh" --check || failed=1
for cmd in git zsh tmux nvim rg fzf jq fd bat; do
    if missing "$cmd"; then
        case "$cmd" in
            fd) missing fdfind || continue ;;
            bat) missing batcat || continue ;;
        esac
        echo "  缺少 $cmd" >&2
        failed=1
    fi
done
for cmd in starship zoxide eza lazygit delta gh yazi btop mise uv shellcheck tree-sitter; do
    if missing "$cmd"; then echo "  可选工具未安装：$cmd"; fi
done
if ! missing nvim && ! nvim -u NONE -i NONE --headless '+if !has("nvim-0.12") | cquit | endif' +qa; then
    echo '  Neovim 未通过 0.12 版本检查，旧版仅启用基础配置。'
fi
if ! missing fzf; then
    version=$(fzf --version | awk 'NR==1 {print $1}')
    if [[ $version =~ ^0\.([0-9]+) ]] && (( BASH_REMATCH[1] < 48 )); then
        echo "  fzf $version 使用旧版快捷键脚本（若已安装）。"
    fi
fi
if missing pbcopy && missing wl-copy && missing xclip; then echo '  未检测到系统剪贴板工具。'; fi
if ! missing zsh && ! zsh -f -c 'autoload -Uz compinit && typeset -f compinit >/dev/null'; then
    echo '  zsh compinit 不可用。' >&2
    failed=1
fi
if ! missing starship; then
    for config in "$repo"/config/starship*.toml; do
        if ! STARSHIP_CONFIG="$config" starship print-config >/dev/null; then failed=1; fi
    done
fi
if ! missing tmux; then
    tmp=$(mktemp -d)
    if ! tmux -S "$tmp/socket" -f /dev/null new-session -d 'sleep 10' ||
       ! tmux -S "$tmp/socket" source-file -n "$repo/config/tmux/tmux.conf"; then
        echo '  tmux 配置检查失败。' >&2
        failed=1
    fi
    tmux -S "$tmp/socket" kill-server 2>/dev/null || true
    rmdir "$tmp" 2>/dev/null || true
fi
if ! git -C "$HOME" config --get user.email >/dev/null 2>&1; then
    echo '  未检测到 Git 邮箱，可编辑 ~/.config/git/config.local。'
fi
if (( failed )); then exit 1; fi
echo '核心工具和配置链接检查通过。'
