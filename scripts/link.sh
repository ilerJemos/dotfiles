#!/usr/bin/env bash
# 部署、检查和恢复共用这份清单。只允许操作清单里的目标。
# 兼容旧版 dotfiles update 经 sh 调用新脚本。
if [ -z "${BASH_VERSION:-}" ]; then exec bash "$0" "$@"; fi
set -euo pipefail
repo=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
: "${HOME:?HOME 未设置}"
root="$HOME/.dotfiles-backup"
mode=${1:-apply}
backup=
failed=0

die() { echo "$*" >&2; exit 1; }
exists() { [[ -e "$1" || -L "$1" ]]; }
linked() { [[ -L "$2" && "$(readlink "$2")" == "$1" ]]; }

# Git 自动读取 XDG 配置，保留用户自己的 ~/.gitconfig（优先级更高）。
# shell 与 git 的私有文件留在用户目录，不链接整个目录。
links() {
    local item
    for item in shell/common shell/platform shell/bash shell/zsh git/config git/ignore \
                git/config.local.example tmux/tmux.conf starship.toml nvim; do
        "$1" "config/$item" ".config/$item"
    done
    for item in .bash_profile .bashrc .zshrc .tmux.conf; do
        "$1" "home/$item" "$item"
    done
    "$1" bin/dotfiles .local/bin/dotfiles
    # 旧版记录可能包含已停用的无字体主题，恢复旧记录仍需识别它。
    if [[ $1 == undo_link ]]; then
        undo_link config/starship-no-nerdfont.toml .config/starship-no-nerdfont.toml
    fi
}

begin_backup() {
    [[ -z "$backup" ]] || return 0
    mkdir -p "$root"
    backup=$(mktemp -d "$root/$(date +%Y%m%d-%H%M%S).XXXXXX")
    echo "本次变更记录：$backup"
    printf '恢复命令：%q --restore %s\n' "$repo/install.sh" "${backup##*/}"
}

save() {
    local rel=$1
    begin_backup
    mkdir -p "$(dirname "$backup/original/$rel")"
    mv "$HOME/$rel" "$backup/original/$rel"
    echo "  已备份 $rel"
}

# 旧版本把目录整体链接到仓库。先移走链接，再复制私有配置。
migrate_dir() {
    local rel=".config/$1" dir="$HOME/.config/$1" private old
    [[ -L "$dir" ]] || return 0
    case "$(readlink "$dir")" in
        */config/"$1") ;;
        *) die "$dir 是外部目录链接，请先检查并手动移开。" ;;
    esac
    if [[ "$mode" == preflight ]]; then return 0; fi
    if [[ "$mode" == --dry-run ]]; then
        echo "  将拆分旧目录链接 $rel"
        return
    fi
    old=$(CDPATH= cd -P "$dir" 2>/dev/null && pwd) || old=
    save "$rel"
    mkdir -p "$dir"
    shift
    for private in "$@"; do
        if [[ -n "$old" && -f "$old/$private" ]]; then
            (umask 077; cp "$old/$private" "$dir/$private")
            chmod 600 "$dir/$private"
        fi
    done
}

deploy() {
    local src="$repo/$1" rel=$2 dest="$HOME/$2"
    [[ -e "$src" ]] || die "源文件缺失：$src"
    [[ "$mode" != preflight ]] || return 0
    if linked "$src" "$dest"; then return 0; fi
    # Bash 只加载一个登录入口，不遮蔽机器上已有的登录配置。
    if [[ $rel == .bash_profile ]] && { exists "$dest" || exists "$HOME/.bash_login" || exists "$HOME/.profile"; }; then
        return 0
    fi
    if [[ "$mode" == --check ]]; then
        echo "  缺失或指向错误：$dest" >&2
        failed=1
        return
    fi
    if [[ "$mode" == --dry-run ]]; then
        if exists "$dest"; then echo "  将备份 $rel"; fi
        echo "  将链接 $rel -> $src"
        return
    fi
    mkdir -p "$(dirname "$dest")"
    begin_backup
    printf '%s\n' "$rel" >> "$backup/links"
    if exists "$dest"; then save "$rel"; fi
    ln -s "$src" "$dest"
    echo "  已链接 $rel"
}

# 两遍执行，先检查全部目标，再更改。备份文件只用作数据。
undo_link() {
    local src="$repo/$1" rel=$2 dest="$HOME/$2" saved="$backup/original/$2"
    [[ -f "$backup/links" ]] && grep -Fxq "$rel" "$backup/links" || return 0
    if exists "$dest" && ! linked "$src" "$dest"; then
        die "恢复中止，目标已改变：$dest"
    fi
    [[ "$mode" == restore ]] || return 0
    if linked "$src" "$dest"; then unlink "$dest"; fi
    # 旧版的整个父目录链接由 restore 单独恢复。
    if [[ ! -L "$(dirname "$saved")" ]] && exists "$saved"; then
        mv "$saved" "$dest"
    fi
    echo "  已撤销 $rel"
}

restore() {
    local id=$1 dir
    [[ "$id" =~ ^[0-9]{8}-[0-9]{6}\.[a-zA-Z0-9]{6}$ ]] || die '请提供变更记录的目录名。'
    backup="$root/$id"
    [[ -d "$backup" && ! -L "$backup" && ! -e "$backup/restored" ]] || die '记录不存在或已恢复。'
    for dir in shell git tmux; do
        if exists "$HOME/.config/$dir" && [[ -L "$HOME/.config/$dir" || ! -d "$HOME/.config/$dir" ]]; then
            die "恢复中止，父目录已改变：$dir"
        fi
    done
    links undo_link
    mode=restore
    links undo_link
    for dir in shell git tmux; do
        if [[ -L "$backup/original/.config/$dir" ]]; then
            # 升级后新写入的本机文件仍保存在 after/ 中。
            mkdir -p "$backup/after"
            if [[ -d "$HOME/.config/$dir" ]]; then
                mv "$HOME/.config/$dir" "$backup/after/$dir"
            fi
            mv "$backup/original/.config/$dir" "$HOME/.config/$dir"
            echo "  已恢复旧目录链接 ${dir}，升级后的私有文件保留在 $backup/after"
        fi
    done
    touch "$backup/restored"
}

case "$mode" in
    --restore) [[ $# == 2 ]] || die '用法：./install.sh --restore <记录名>'; restore "$2"; exit ;;
    --check) links deploy; exit "$failed" ;;
    --dry-run|apply) ;;
    *) die '用法：./install.sh [--dry-run | --check | --restore <记录名>]' ;;
esac
process_links() {
    migrate_dir shell local.sh
    migrate_dir git config.local
    migrate_dir tmux
    links deploy
    # 只回收本仓库创建的旧链接，保留同名普通文件及其他仓库的链接。
    local retired=.config/starship-no-nerdfont.toml
    if linked "$repo/config/starship-no-nerdfont.toml" "$HOME/$retired"; then
        case "$mode" in
            --dry-run) echo "  将备份已停用的链接 $retired" ;;
            apply)
                begin_backup
                printf '%s\n' "$retired" >> "$backup/links"
                save "$retired" ;;
        esac
    fi
}
if [[ "$mode" == apply ]]; then
    mode=preflight
    process_links
    mode=apply
fi
process_links
if [[ "$mode" == apply ]]; then
    mkdir -p "$HOME/.config/zsh/completions"
    # 让 git config --global 写入本机文件，避免改动共享的 XDG 配置。
    for private in "$HOME/.config/shell/local.sh" "$HOME/.gitconfig"; do
        if ! exists "$private"; then
            (umask 077; set -C; : > "$private")
        fi
    done
    if [[ -z "$backup" ]]; then echo '配置链接已就绪，无需变更。'; fi
fi
