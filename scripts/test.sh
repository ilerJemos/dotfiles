#!/usr/bin/env bash
# 离线回归。仅使用临时 HOME、临时 Git 远端、模拟包管理器。
set -euo pipefail
repo=$(CDPATH= cd -P "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tmp=$(cd -P "$tmp" && pwd)
unset DOTFILES_PROXY_URL ZDOTDIR DOTFILES_DIR GIT_CONFIG_GLOBAL GIT_DIR GIT_WORK_TREE
export GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file
use_home() {
    export HOME="$tmp/$1"
    mkdir -p "$HOME"
    export XDG_CONFIG_HOME="$HOME/.config" XDG_CACHE_HOME="$HOME/.cache"
    export XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state"
    cd "$HOME"
}
reject() {
    if "$@" >"$tmp/rejected" 2>&1; then echo "预期失败却成功：$1" >&2; exit 1; fi
}

use_home 'new home'
echo '测试预览、冲突文件、重复部署、Git 身份与恢复'
echo original > .zshrc
echo 'export EXISTING_LOGIN=1' > .bash_profile
echo '[user]' > .gitconfig
echo '  name = Test' >> .gitconfig
ln -s /no/such/file .bashrc
mkdir -p .config/git .config/shell .config/nvim
echo 'export TEST_DOTFILES=ok' > .config/shell/local.sh
echo 'keep' > .config/nvim/private
echo '[user]' > .config/git/config.local
echo '  email = test@example.org' >> .config/git/config.local
"$repo/bootstrap.sh" --dry-run >/dev/null
[[ ! -e .dotfiles-backup && ! -L .zshrc ]]
reject "$repo/bootstrap.sh" --unknown
reject "$repo/bootstrap.sh" --apps --link-only
"$repo/bootstrap.sh" --link-only >/dev/null
"$HOME/.local/bin/dotfiles" setup --link-only >/dev/null
records=(.dotfiles-backup/*)
[[ ${#records[@]} == 1 && ! -L .config/shell && ! -L .config/git ]]
[[ $(git config user.name) == Test && $(git config user.email) == test@example.org ]]
[[ $(git config alias.s) == 'status -sb' ]]
[[ $(.local/bin/dotfiles path) == "$repo" ]]
[[ ! -L .bash_profile && -f .bash_profile ]]

echo '测试 Git 忽略规则和代理隔离'
mkdir project
git -C project init -q
for file in .env .env.local cert.pem private.key node_modules/pkg/index.js .claude/settings.local.json; do
    git -C project check-ignore -q --no-index "$file"
done
reject git -C project check-ignore -q --no-index .env.example
printf '[http]\n    proxy = http://localhost:9999\n' > .config/git/config.proxy
cp .config/git/config.proxy "$tmp/old-proxy"
reject git config --get http.proxy
unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY
export DOTFILES_PROXY_URL=http://localhost:9998
check_shell='
    [[ $TEST_DOTFILES == ok && -z ${http_proxy:-} ]] &&
    type y >/dev/null &&
    proxy_on && [[ $http_proxy == "$DOTFILES_PROXY_URL" ]] &&
    proxy_off && [[ -z ${http_proxy:-} ]]
'
if command -v zsh >/dev/null; then
    zsh -ic "$check_shell" </dev/null > "$tmp/zsh-log"
    reject grep -F "$DOTFILES_PROXY_URL" "$tmp/zsh-log"
fi
bash --noprofile -ic "$check_shell" </dev/null > "$tmp/bash-log"
reject grep -F "$DOTFILES_PROXY_URL" "$tmp/bash-log"
cmp "$tmp/old-proxy" .config/git/config.proxy
unset DOTFILES_PROXY_URL
id=${records[0]##*/}
unlink .zshrc
echo changed > .zshrc
reject "$repo/install.sh" --restore "$id"
[[ -L .config/nvim && $(cat .zshrc) == changed ]]
mv .zshrc edit
.local/bin/dotfiles restore "$id" >/dev/null
[[ $(cat .zshrc) == original && $(readlink .bashrc) == /no/such/file ]]
[[ -f .config/nvim/private && ! -e .local/bin/dotfiles ]]
reject "$repo/install.sh" --restore "$id"

echo '测试旧版整体目录链接迁移'
use_home legacy
mkdir -p .config "$tmp/old/config/"{git,shell,tmux}
for dir in git shell tmux; do ln -s "$tmp/old/config/$dir" ".config/$dir"; done
ln -s "$repo/config/starship-no-nerdfont.toml" .config/starship-no-nerdfont.toml
echo private > .config/shell/local.sh
echo identity > .config/git/config.local
echo plain > .config/shell/starship-font
echo "# proxy" > .config/git/config.proxy
"$repo/install.sh" >/dev/null
[[ ! -L .config/shell && $(cat .config/shell/local.sh) == private ]]
[[ ! -L .config/git && $(cat .config/git/config.local) == identity ]]
[[ ! -e .config/shell/starship-font && ! -e .config/git/config.proxy ]]
[[ ! -L .config/starship-no-nerdfont.toml ]]
echo modified > .config/shell/local.sh
records=(.dotfiles-backup/*)
"$repo/install.sh" --restore "${records[0]##*/}" >/dev/null
[[ -L .config/shell && $(cat .config/shell/local.sh) == private ]]
[[ -L .config/starship-no-nerdfont.toml && $(cat .config/shell/starship-font) == plain && -f .config/git/config.proxy ]]
[[ $(cat "${records[0]}/after/shell/local.sh") == modified ]]

echo '测试可携带快照和远程入口（Git 只允许本地传输）'
use_home snapshot
mkdir src
bash "$repo/scripts/package.sh" "$HOME/src" >/dev/null
bash src/dotfiles-setup.sh --dry-run > "$tmp/contents"
if grep -E '/(secrets|local.sh|config.local|config.proxy|starship-font)$|^\.git/' "$tmp/contents"; then exit 1; fi
[[ ! -e dotfiles ]]
bash src/dotfiles-setup.sh --link-only >/dev/null
reject bash src/dotfiles-setup.sh --link-only
reject .local/bin/dotfiles update
git config --global user.name Snapshot
[[ -L .config/git/config && $(git config user.name) == Snapshot ]]
cd dotfiles
git init -q -b main
git add .
git -c user.name=Test -c user.email=test@example.org commit -qm initial
origin=$PWD
use_home remote
git config --global "url.file://$origin.insteadOf" https://github.com/ilerJemos/dotfiles.git
entry=$(cat "$repo/bootstrap.sh")
bash -c "$entry" -- --dry-run >/dev/null
[[ ! -e dotfiles ]]
bash -c "$entry" -- --link-only >/dev/null
bash -c "$entry" -- --link-only >/dev/null
[[ -L .zshrc && -d dotfiles/.git ]]
echo changed >> dotfiles/README.md
reject bash -c "$entry" -- --link-only

echo '测试包管理器参数、软件源缺包和安装失败'
use_home packages
mkdir mocks
export PATH="$HOME/mocks:$PATH"
cat >mocks/sudo <<'MOCK'
#!/bin/sh
echo "$@" >> "$HOME/calls"
exit "${FAIL_INSTALL:-0}"
MOCK
cp mocks/sudo mocks/brew
cat >mocks/apt-cache <<'MOCK'
#!/bin/sh
if [ "$2" = yazi ]; then echo 'Candidate: (none)'; else echo 'Candidate: 1'; fi
MOCK
cat >mocks/dnf <<'MOCK'
#!/bin/sh
if [ "$3" = yazi ]; then exit 1; fi
echo "$3.x86_64"
MOCK
printf '#!/bin/sh\necho Linux\n' >mocks/uname
cp mocks/sudo mocks/apt-get
chmod +x mocks/*
bash "$repo/scripts/install.sh" brew 1
grep -q 'Brewfile.apps' calls
bash "$repo/scripts/install.sh" dnf
grep -q "dnf install -y .*fd-find .*zoxide" calls
if grep 'dnf install' calls | grep -q yazi; then exit 1; fi
bash "$repo/scripts/install.sh" pacman
grep -q 'pacman -S --needed .*github-cli' calls
bash "$repo/scripts/install.sh" apt >/dev/null
grep -q 'apt-get install -y .*fd-find' calls
if grep 'apt-get install' calls | grep -q yazi; then exit 1; fi
"$repo/bin/dotfiles" install >/dev/null
[[ ! -e .zshrc && ! -e .dotfiles-backup ]]
reject "$repo/bootstrap.sh" --deps-only --link-only
export FAIL_INSTALL=1
reject bash "$repo/scripts/install.sh" dnf
reject "$repo/bootstrap.sh"
[[ ! -e .zshrc && ! -e .dotfiles-backup ]]
unset FAIL_INSTALL
for cmd in zsh tmux nvim rg fzf jq fdfind batcat starship; do cp mocks/sudo "mocks/$cmd"; done
"$repo/bootstrap.sh" >result
grep -q '核心工具和配置链接检查通过' result
[[ -L .zshrc ]]
echo '全部通过'
