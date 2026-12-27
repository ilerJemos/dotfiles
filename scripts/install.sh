#!/usr/bin/env bash
# bootstrap.sh 负责检测平台、准备 Homebrew 和传入模块选择。
set -euo pipefail
repo=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
platform=${1:-}
if [[ -z $platform ]]; then
    if [[ $(uname -s) == Darwin ]]; then platform=brew
    elif command -v apt-get >/dev/null; then platform=apt
    elif command -v dnf >/dev/null; then platform=dnf
    elif command -v pacman >/dev/null; then platform=pacman
    fi
fi
apps=${2:-0}

case "$platform" in
    brew)
        files=("$repo/Brewfile")
        if (( apps )); then files+=("$repo/Brewfile.apps"); fi
        for file in "${files[@]}"; do
            echo "==> brew bundle --no-upgrade --file=$file"
            if [[ ${3:-} == --dry-run ]]; then
                cat "$file"
            else
                brew bundle --no-upgrade --file="$file"
            fi
        done ;;
    apt|pacman|dnf)
        file="$repo/$platform-packages.txt"
        if [[ ${3:-} == --dry-run ]]; then
            echo "==> $platform 安装清单"
            cat "$file"
            if [[ $platform == pacman ]]; then cat "$repo/aur-packages.txt"; fi
            exit 0
        fi
        if [[ $platform == apt ]]; then sudo apt-get update; fi
        packages=()
        while read -r name _; do
            case "$name" in
                ''|'#'*) continue ;;
                '?'*)
                    name=${name#?}
                    candidate=$(LC_ALL=C apt-cache policy "$name" | awk '/Candidate:/ {print $2}')
                    if [[ -z "$candidate" || "$candidate" == '(none)' ]]; then
                        echo "  跳过：当前源没有 $name"
                        continue
                    fi ;;
            esac
            packages+=("$name")
        done < "$file"
        if [[ $platform == apt ]]; then
            sudo apt-get install -y "${packages[@]}"
        elif [[ $platform == dnf ]]; then
            for name in "${packages[@]}"; do
                sudo dnf install -y "$name" || echo "  Fedora 未能安装 $name，稍后检查核心工具。" >&2
            done
        else
            sudo pacman -S --needed "${packages[@]}"
            for helper in yay paru; do
                command -v "$helper" >/dev/null || continue
                while read -r name _; do
                    case "$name" in ''|'#'*) continue ;; esac
                    pacman -Q "$name" >/dev/null 2>&1 && continue
                    "$helper" -S --needed "$name" || echo "  AUR 未能安装 $name" >&2
                done < "$repo/aur-packages.txt"
                break
            done
        fi ;;
    *) echo "不支持的包管理器 $platform" >&2; exit 1 ;;
esac

if [[ ${3:-} != --dry-run && ! -e "$HOME/.tmux/plugins/tpm" ]]; then
    git clone --depth 1 https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm" ||
        echo '  可选的 tmux 插件管理器下载失败，已保留内置功能。' >&2
fi
