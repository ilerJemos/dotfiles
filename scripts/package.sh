#!/usr/bin/env bash
# 把明确列出的工作区文件打包。所有本机私有文件、密钥和 .git 都留在原机。
set -euo pipefail
output=$(CDPATH= cd -P "${1:-$(dirname "$0")/..}" && pwd)
cd "$(dirname "$0")/.."
files=(
    bootstrap.sh install.sh Brewfile Brewfile.apps apt-packages.txt pacman-packages.txt dnf-packages.txt
    bin/dotfiles README.md home/.bash_profile home/.bashrc home/.zshrc home/.tmux.conf local/local.sh.example
    config/git/{config,config.local.example,ignore} config/tmux/tmux.conf config/starship.toml
    config/shell/common/{alias,env,functions,init,path}.sh config/shell/platform/{linux,macos}.sh
    config/shell/bash/{bashrc,completion.bash} config/shell/zsh/{zshrc,completion.zsh}
    config/nvim/{init.lua,nvim-pack-lock.json,lua/options.lua}
    config/nvim/lua/configs/{autopairs,blink,gitsigns,indent-blankline,lsp,lualine,neo-tree,tokyonight,treesitter,ts-comments,which-key}.lua
    scripts/{doctor,install,link,update}.sh
)
for file in "${files[@]}"; do
    [[ -f "$file" && ! -L "$file" ]] || { echo "缺少普通文件 $file" >&2; exit 1; }
done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
COPYFILE_DISABLE=1 tar -czf "$tmp/files.tgz" "${files[@]}"
out="$tmp/dotfiles-setup.sh"
cat > "$out" <<'HEADER'
#!/usr/bin/env bash
# 自解压 dotfiles 快照，可用 --dry-run 查看清单。
set -euo pipefail
dest=${DOTFILES_DIR:-"$HOME/dotfiles"}
[[ "$dest" == /* ]] || { echo 'DOTFILES_DIR 必须为绝对路径。' >&2; exit 1; }
payload() {
    if [[ $(uname -s) == Darwin ]]; then decoder=-D; else decoder=-d; fi
    base64 "$decoder" <<'PAYLOAD'
HEADER
base64 < "$tmp/files.tgz" | fold -w 76 >> "$out"
printf '\n' >> "$out"
cat >> "$out" <<'FOOTER'
PAYLOAD
}
apps=0
links=0
for arg in "$@"; do
    case "$arg" in
        --dry-run) echo "将解压到 $dest"; payload | tar -tzf -; exit ;;
        --apps) apps=1 ;;
        --link-only) links=1 ;;
        *) echo '用法：bash dotfiles-setup.sh [--apps | --link-only | --dry-run]' >&2; exit 2 ;;
    esac
done
(( !apps || !links )) || { echo '--apps 与 --link-only 不能同时使用。' >&2; exit 2; }
if (( apps )) && [[ $(uname -s) != Darwin ]]; then echo '--apps 仅适用于 macOS。' >&2; exit 2; fi
(( EUID != 0 )) || { echo '请用普通用户运行。' >&2; exit 1; }
if [[ -e "$dest" || -L "$dest" ]]; then
    echo "$dest 已存在，请在该目录运行 ./bootstrap.sh，或另设 DOTFILES_DIR。" >&2
    exit 1
fi
mkdir -p "$(dirname "$dest")"
mkdir "$dest"
payload | tar -xzf - -C "$dest"
exec bash "$dest/bootstrap.sh" "$@"
FOOTER
chmod +x "$out"
mv "$out" "$output/dotfiles-setup.sh"
echo "已生成 $output/dotfiles-setup.sh"
