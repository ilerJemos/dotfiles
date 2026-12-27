#!/usr/bin/env bash
# bootstrap.sh 统一检测平台并准备 Homebrew。
set -euo pipefail
repo=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
platform=${1:?请运行 ./bootstrap.sh}
apps=${2:-0}

if [[ $platform == brew ]]; then
    files=("$repo/Brewfile")
    if (( apps )); then files+=("$repo/Brewfile.apps"); fi
    for file in "${files[@]}"; do
        echo "==> brew bundle --no-upgrade --file=$file"
        if [[ ${3:-} == --dry-run ]]; then
            cat "$file"
        else
            brew bundle --no-upgrade --file="$file"
        fi
    done
    exit 0
fi

case "$platform" in
    apt|dnf|pacman) file="$repo/$platform-packages.txt" ;;
    *) echo "不支持的包管理器 $platform" >&2; exit 1 ;;
esac
if [[ ${3:-} == --dry-run ]]; then
    echo "==> $platform 安装清单"
    cat "$file"
    exit 0
fi

if [[ $platform == apt ]]; then sudo apt-get update; fi
packages=()
while read -r name _; do
    case "$name" in
        ''|'#'*) continue ;;
        '?'*)
            name=${name#?}
            case "$platform" in
                apt) candidate=$(LC_ALL=C apt-cache policy "$name" | awk '/Candidate:/ {print $2}') ;;
                dnf) candidate=$(dnf -q list "$name" 2>/dev/null) || candidate= ;;
                *) echo "不支持的可选包标记：$name" >&2; exit 1 ;;
            esac
            if [[ -z "$candidate" || "$candidate" == '(none)' ]]; then
                echo "  跳过：未找到可选包 $name"
                continue
            fi ;;
    esac
    packages+=("$name")
done < "$file"

case "$platform" in
    apt)    sudo apt-get install -y "${packages[@]}" ;;
    dnf)    sudo dnf install -y "${packages[@]}" ;;
    pacman) sudo pacman -S --needed "${packages[@]}" ;;
esac
