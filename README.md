# Jemos 的 dotfiles

在已装好系统的新机器上，用一条命令安装开发工具，部署 Bash、Zsh、Git、tmux、Neovim 和 Starship 配置。支持 macOS、Debian / Ubuntu、Fedora 和 Arch Linux。安装器参考了 [Shorin 的一键配置指南](https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide) 和[分模块安装脚本](https://github.com/SHORiN-KiWATA/shorin-arch-setup)。

## 换机

### 从 GitHub 安装

以下命令读取 GitHub 的 `main` 分支。若想先了解安装过程，可查看 [bootstrap.sh](bootstrap.sh)。

```sh
setup=$(curl -fsSL https://raw.githubusercontent.com/ilerJemos/dotfiles/main/bootstrap.sh) && bash -c "$setup" --
```

在新 Mac 上，想一起装 Ghostty、Raycast、Zed、OrbStack、Chrome、Obsidian、LocalSend、IINA 和 JetBrains Mono Nerd Font，可以用这条命令。

```sh
setup=$(curl -fsSL https://raw.githubusercontent.com/ilerJemos/dotfiles/main/bootstrap.sh) && bash -c "$setup" -- --apps
```

- 用普通用户在终端运行。需要 Bash、curl、网络和安装软件所需的管理员权限。过程中可能需要输入密码、确认安装或完成 Apple 开发者工具安装。
- 默认克隆到 `~/dotfiles`。可以先执行 `export DOTFILES_DIR="$HOME/Projects/dotfiles"` 改位置。目录已存在时，只接受来源匹配、工作区干净的 main 分支，并尝试快进更新。
- 安装后新开终端或运行 `exec zsh`。脚本保留默认登录 shell。请保留仓库目录，配置链接指向这里。

### 带走当前工作区的版本

在旧机器的仓库运行 `./scripts/package.sh`，把生成的 `dotfiles-setup.sh` 复制到新机下载目录。新机执行以下命令。

```sh
bash ~/Downloads/dotfiles-setup.sh
```

可以加 `--apps`、`--link-only` 或 `--dry-run`。快照按文件清单打包，包含未提交的配置修改，排除 Git 历史、`local/secrets`、`local.sh` 和 `config.local`。请将私密数据放在这些独立位置。安装软件仍需要联网，单独部署链接可以离线完成。

快照仅解压到新目录。中途失败可在已解压目录中重跑 `./bootstrap.sh`。快照没有 Git 历史，需要持续在线更新时可把 Git 版克隆到另一个目录，再运行新仓库的 `./bootstrap.sh` 切换链接。

### 已有本地仓库

```sh
./bootstrap.sh --dry-run        # 预览依赖清单和链接冲突，不写入
./bootstrap.sh                  # 装命令行工具、部署、检查
./bootstrap.sh --apps           # macOS 额外安装图形应用
./bootstrap.sh --link-only      # 仅部署并检查链接
./bootstrap.sh --deps-only      # 仅装命令行工具
./install.sh                    # 保留原来的仅链接入口
```

## 安装范围

| 平台 | 清单 | 行为 |
| --- | --- | --- |
| macOS | [Brewfile](Brewfile) 和可选的 [Brewfile.apps](Brewfile.apps) | 缺少 Homebrew 时运行[官方安装器](https://brew.sh/)，使用 [Bundle 的 --no-upgrade](https://docs.brew.sh/Brew-Bundle-and-Brewfile) 安装缺失项目 |
| Debian / Ubuntu | [apt-packages.txt](apt-packages.txt) | 刷新软件索引，带 `?` 的包仅在源中有候选版本时安装。兼容 `batcat` 和 `fdfind` |
| Fedora | [dnf-packages.txt](dnf-packages.txt) | 通过 [dnf list](https://dnf5.readthedocs.io/en/latest/commands/list.8.html) 检查带 `?` 的可选包，合并安装可用项 |
| Arch Linux | [pacman-packages.txt](pacman-packages.txt) | 使用 `pacman -S --needed` 和官方仓库。请保持系统和包数据库同步，过期时按正常流程执行完整系统更新 |

命令行工具包括 mise、uv、ShellCheck、btop、Yazi、Lazygit、Delta、fzf、ripgrep、fd、bat、eza 和 zoxide。实际安装项以系统清单和软件源为准。安装器只处理用户环境和所列软件，保留系统桌面、驱动和软件源。

所有平台都通过系统包管理器安装工具。装包失败会在替换配置前停止。修复网络或包管理器后可重跑同一命令。已安装的软件会保留。远程模式的 `--dry-run` 只说明流程，快照模式列出打包文件，本地仓库的预览会检查具体冲突。

## 配置和私有数据

默认使用 `~/.config`。部署会备份并替换 `~/.zshrc`、`~/.bashrc`、`~/.tmux.conf`、`~/.config/nvim` 等同名项。若已有 `~/.bash_profile`、`~/.bash_login` 或 `~/.profile`，保留原登录入口。完整范围见 [scripts/link.sh](scripts/link.sh) 的 `links` 函数。

**旧 shell 配置不会自动合并。** 请把仍需要的 PATH、代理和其他本机设置从备份迁到 `~/.config/shell/local.sh`，参考 [local.sh.example](local/local.sh.example)。SSH 密钥、令牌、账号登录状态和个人文档需单独迁移。

- Git 会读取 `~/.config/git/config`，已有的 `~/.gitconfig` 保留并优先。新机可用 `git config --global user.name "你的名字"` 和 `git config --global user.email "你的邮箱"` 设置身份，也可以按 [config.local.example](config/git/config.local.example) 创建 `~/.config/git/config.local`。
- 旧版整体链接的 shell、git 和 tmux 目录会拆开。现有 `shell/local.sh` 和 `git/config.local` 会复制到用户目录。旧仓库中的私有文件保留。
- 配置代理地址不会自动开启代理。设置 `DOTFILES_PROXY_URL` 后，用 `proxy_on` 在当前终端启用。旧版的 `config.proxy` 不再加载。若 `local.sh` 主动调用了 `proxy_on`，该调用仍然有效。
- Starship 统一使用普通字体可显示的提示符，移除自动探测和字体切换命令。旧版的无字体主题链接仅在指向本仓库时备份移走。
- Zsh 使用原生 compinit，支持自动建议和语法高亮。私人补全放在 `~/.config/zsh/completions`。Bash 使用可用的 bash-completion。
- Neovim 支持 `vim.pack` 时，首次启动会按锁文件获取插件，可能提示确认下载。旧版保留基本编辑配置。已在 PATH 里的 clangd、pyright-langserver 和 gopls 会按文件类型启用。需要额外的语法解析器时用 [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter) 的 `:TSInstall python` 等命令安装。
- tmux 使用内置分屏和复制功能，保留前缀 `Ctrl-b`。按前缀后用 `|` 或 `-` 分屏，`r` 重载。支持 pbcopy、wl-copy 和 xclip，不依赖插件管理器。

## 日常操作

| 命令 | 用途 |
| --- | --- |
| `dotfiles doctor` | 检查链接、核心工具和缺失的可选工具 |
| `dotfiles path` | 查看配置来源目录 |
| `dotfiles status` / `dotfiles update` | Git 版查看状态或快进更新并重建链接 |
| `dotfiles install` | 单独安装系统依赖 |
| `dotfiles setup` | 重跑安装，补齐新增依赖 |
| `y` / `z 关键词` | 退出 Yazi 后切换到浏览目录 / 跳转常用目录 |
| `lg` / `gd` | 打开 Lazygit / 使用 Delta 查看 git diff |
| `proxy_on` / `proxy_off` / `proxy_status` | 开关或检查当前终端的代理环境变量 |

## 从旧版升级

Git 版先运行 `dotfiles update`，再执行 `dotfiles install` 补齐依赖并新开终端。旧的 `install-brew`、`install-nvim` 和 `install-aur` 子命令已移除。已有的手动安装、AUR 助手、tmux 插件和语言服务器都会保留。若此前手动安装过 Neovim，可用 `command -v nvim` 查看当前使用的版本路径。

## 备份与恢复

有变更时脚本会输出恢复命令。每次记录都保存在 `~/.dotfiles-backup/<日期-时间.随机串>/`，原文件按相对路径放在 `original/`。重复部署正确的链接不会新增记录。

```sh
ls -lt ~/.dotfiles-backup
dotfiles restore <记录名>      # 用刚才输出的完整目录名替换 <记录名>
```

也可以在部署时的仓库中运行 `./install.sh --restore <记录名>`。如有多次变更，请按相反顺序恢复。恢复会先检查目标，发现链接已经被其他文件或链接替换时会停止。恢复旧版目录链接时，拆分后新增的本机文件保留在记录的 `after/` 中。

恢复范围限于本次配置链接和被替换的原文件。已安装的软件、Git 更新、空目录和独立的本机私有文件会保留。直接编辑链接指向的仓库内容时，请用 Git 管理历史。

## 验证

在开发仓库运行 `./scripts/test.sh`，测试使用临时 HOME、本地 Git 远端和模拟包管理器。运行 `./scripts/test-home.sh` 或 `./scripts/test-home.sh bash` 可以进入临时交互环境，退出后自动清理。
