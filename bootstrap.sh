#!/usr/bin/env bash
# 可从仓库执行，也可由 bash -c 直接引导新机器。兼容 macOS 自带的 Bash 3.2。
set -euo pipefail

usage() {
    cat <<'HELP'
用法  ./bootstrap.sh [--dry-run] [--apps | --link-only | --deps-only]
  默认         安装命令行工具、部署配置并检查
  --apps       加装 Brewfile.apps 中的 macOS 应用
  --link-only  仅部署配置，不调用包管理器
  --deps-only  仅安装命令行工具，不替换配置
  --dry-run    预览操作，不安装、不克隆、不写入
远程执行时 DOTFILES_DIR 指定仓库路径，默认 ~/dotfiles。
HELP
}

die() { printf '错误：%s\n' "$*" >&2; exit 1; }
has() { command -v "$1" >/dev/null 2>&1; }

prepare_brew() {
    export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
    if ! has brew; then
        echo '==> 安装 Homebrew（可能需要管理员密码和开发者工具）'
        local installer
        installer=$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)
        /bin/bash -c "$installer"
        has brew || die '未找到 brew，请检查 Homebrew 安装结果后重试。'
    fi
}

checkout() {
    local url=https://github.com/ilerJemos/dotfiles.git
    if [[ -e "$repo" || -L "$repo" ]]; then
        [[ -d "$repo/.git" ]] || die "$repo 已存在且不是独立仓库，请指定其他 DOTFILES_DIR。"
        case "$(git -C "$repo" config --get remote.origin.url)" in
            "$url"|"${url%.git}"|git@github.com:ilerJemos/dotfiles.git) ;;
            *) die "$repo 的 origin 不匹配，已停止。" ;;
        esac
        [[ "$(git -C "$repo" symbolic-ref --short HEAD)" == main ]] || die '当前分支不是 main。'
        local changes
        changes=$(git -C "$repo" status --porcelain)
        [[ -z "$changes" ]] || die '仓库有本地改动，请先处理或直接运行本地 ./bootstrap.sh。'
        git -C "$repo" pull --ff-only origin main
    else
        git clone --branch main -- "$url" "$repo"
    fi
}

main() {
    local deps_only=0 dry=0 apps=0 link_only=0 remote=0 repo platform
    for arg in "$@"; do
        case "$arg" in
            --dry-run) dry=1 ;;
            --apps) apps=1 ;;
            --link-only) link_only=1 ;;
            --deps-only) deps_only=1 ;;
            -h|--help) usage; return ;;
            *) usage >&2; exit 2 ;;
        esac
    done
    (( apps + link_only + deps_only <= 1 )) || die '--apps、--link-only 和 --deps-only 只能选一个。'
    if [[ -n "${BASH_SOURCE[0]:-}" ]]; then
        repo=$(CDPATH= cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)
    else
        remote=1
        repo=${DOTFILES_DIR:-"$HOME/dotfiles"}
        [[ "$repo" == /* ]] || die 'DOTFILES_DIR 必须为绝对路径。'
    fi

    case "$(uname -s)" in
        Darwin) platform=brew ;;
        Linux)
            if has apt-get; then platform=apt
            elif has dnf; then platform=dnf
            elif has pacman; then platform=pacman
            else platform=unknown
            fi ;;
        *) platform=unknown ;;
    esac
    (( !apps )) || [[ "$platform" == brew ]] || die '--apps 仅适用于 macOS。'
    (( link_only )) || [[ "$platform" != unknown ]] || die '没有受支持的包管理器，可使用 --link-only。'

    if (( dry )); then
        echo "预览：${repo}（${platform}）"
        if (( remote )); then
            echo '将准备 Git，通过 HTTPS 克隆或快进更新 main。'
            (( link_only )) || echo "将安装命令行工具。"
            (( !apps )) || echo "将安装 Brewfile.apps 中的图形应用。"
            (( deps_only )) || echo '将备份冲突项、创建配置链接并检查。详细预览请在仓库运行 ./bootstrap.sh --dry-run。'
            return
        fi
        (( link_only )) || bash "$repo/scripts/install.sh" "$platform" "$apps" --dry-run
        (( deps_only )) || bash "$repo/scripts/link.sh" --dry-run
        return
    fi

    (( EUID != 0 )) || die '请用目标用户执行，安装系统包时会单独使用 sudo。'
    if [[ "$platform" == brew ]] && (( !link_only )); then prepare_brew; fi
    if (( remote )); then
        if ! has git; then
            (( !link_only )) || die '--link-only 远程引导需要 Git。'
            case "$platform" in
                apt) sudo apt-get update; sudo apt-get install -y git ca-certificates ;;
                dnf) sudo dnf install -y git ca-certificates ;;
                pacman) sudo pacman -S --needed git ;;
                *) die '请先安装 Git。' ;;
            esac
        fi
        checkout
        # 由刚检出的同一版本完成后续操作，避免下载与克隆之间的版本差异。
        exec bash "$repo/bootstrap.sh" "$@"
    fi

    if (( !link_only )); then
        bash "$repo/scripts/install.sh" "$platform" "$apps"
    fi
    if (( deps_only )); then return 0; fi
    bash "$repo/scripts/link.sh"
    if (( link_only )); then
        bash "$repo/scripts/link.sh" --check
    else
        bash "$repo/scripts/doctor.sh"
    fi
    echo '部署完成。请新开终端，或执行 exec zsh。'
}

main "$@"
