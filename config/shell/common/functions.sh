# common/functions.sh - 常用函数（POSIX 兼容，bash/zsh 共用）
# 仅定义函数，不在 source 时执行任何逻辑，零启动开销。

# 创建目录并进入
mkcd() {
    mkdir -p "$1" && cd "$1" || return 1
}

# 按扩展名解压压缩包
extract() {
    [ -z "$1" ] && { echo "usage: extract <file>" >&2; return 1; }
    [ -f "$1" ] || { echo "extract: $1: 不是文件" >&2; return 1; }
    case "$1" in
        *.tar.gz|*.tgz)    tar xzf "$1" ;;
        *.tar.bz2|*.tbz2)  tar xjf "$1" ;;
        *.tar.xz|*.txz)    tar xJf "$1" ;;
        *.tar)             tar xf "$1" ;;
        *.zip)             unzip "$1" ;;
        *.gz)              gunzip "$1" ;;
        *.bz2)             bunzip2 "$1" ;;
        *.xz)              unxz "$1" ;;
        *.7z)
            if command -v 7z >/dev/null 2>&1; then 7z x "$1"; else 7zz x "$1"; fi ;;
        *) echo "extract: $1: 未知格式" >&2; return 1 ;;
    esac
}

# 只对当前 shell 及其子进程生效。代理地址可能含凭据，不回显也不写入 Git。
proxy_on() {
    local url="${1:-${DOTFILES_PROXY_URL:-}}" bypass="${DOTFILES_NO_PROXY:-localhost,127.0.0.1,::1}"
    if [ -z "$url" ]; then
        echo '请传入代理地址，或在 ~/.config/shell/local.sh 设置 DOTFILES_PROXY_URL。' >&2
        return 1
    fi
    export http_proxy="$url" HTTP_PROXY="$url" https_proxy="$url" HTTPS_PROXY="$url"
    export all_proxy="$url" ALL_PROXY="$url" no_proxy="$bypass" NO_PROXY="$bypass"
    proxy_status
}

proxy_off() {
    unset http_proxy HTTP_PROXY https_proxy HTTPS_PROXY all_proxy ALL_PROXY no_proxy NO_PROXY
    proxy_status
}

proxy_status() {
    if [ -n "${http_proxy:-}${https_proxy:-}${all_proxy:-}${HTTP_PROXY:-}${HTTPS_PROXY:-}${ALL_PROXY:-}" ]; then
        echo '代理环境变量已设置'
    else
        echo '代理环境变量未设置'
    fi
}

dotfiles_update() {
    "$HOME/.local/bin/dotfiles" update
}

# 退出 Yazi 后让当前 shell 跟随最后浏览的目录。
y() {
    local cwd_file cwd result=0
    command -v yazi >/dev/null 2>&1 || { echo '未安装 yazi' >&2; return 127; }
    cwd_file=$(mktemp "${TMPDIR:-/tmp}/yazi-cwd.XXXXXX") || return 1
    yazi "$@" --cwd-file="$cwd_file" || result=$?
    cwd=$(cat "$cwd_file")
    command rm -f "$cwd_file"
    if [ "$result" -ne 0 ]; then return "$result"; fi
    if [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then cd -- "$cwd" || return 1; fi
}
