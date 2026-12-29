# gitMe

在同一台 Mac 上交替使用 GitHub 和 Gitee，进入哪个仓库，就用哪个平台的名字和邮箱提交。配置一次，之后照常用 `git commit` 和 `git push`，不用来回改全局 Git 配置。

gitMe 分开处理两件事：

- **提交署名**由仓库的远程地址决定。gitMe 用 Git 原生的 `includeIf` 规则选择姓名和邮箱。
- **SSH 登录**由目标主机决定。gitMe 先检查当前登录账号，需要时再帮你创建密钥、打开授权页并验证登录。

## 快速开始

需要 Git 2.36+、Python 3.8+ 和 OpenSSH。以下步骤以 macOS 和 zsh 为例，无需安装第三方 Python 包。

### 1. 安装

在项目根目录运行：

```sh
mkdir -p ~/.local/bin
install -m 755 gitme ~/.local/bin/gitme
gitme --help
```

如果提示找不到 `gitme`，把下面这行加到 `~/.zshrc`，然后重新打开终端：

```sh
export PATH="$HOME/.local/bin:$PATH"
```

### 2. 配置两个账号

```sh
gitme setup
gitme enable
```

`setup` 依次询问 GitHub 和 Gitee 的三项信息，`enable` 开启自动署名。

| 输入项 | 怎么填 |
| --- | --- |
| 提交显示名 | 希望在提交记录里显示的名字，可以与登录用户名不同 |
| 提交邮箱 | 对应账号已验证的邮箱或平台提供的隐私邮箱。这个地址会写入提交历史 |
| 平台登录用户名 | 个人主页地址里的用户名，例如 `github.com/alice` 填 `alice`，不带 `@` |

接下来向导会自动检查 SSH 登录。账号匹配时保留原配置。如果需要新密钥，按提示设置私钥口令，输入时终端不会显示字符。

在 macOS 上，gitMe 会尝试复制公钥并打开 [GitHub](https://github.com/settings/keys) 或 [Gitee](https://gitee.com/profile/sshkeys) 的公钥设置页。确认网页上登录的是目标账号，添加 SSH 公钥，粘贴并保存，再回终端按回车。**只上传公钥，私钥和口令留在本机。** 首次连接时请核对主机指纹。

只用 HTTPS 可以把第一条命令换成 `gitme setup --no-ssh`。gitMe 提供用户名提示，实际登录由现有凭据助手处理，不保存密码或令牌。

### 3. 在仓库中检查

```sh
gitme status
```

查看匹配的平台、姓名和邮箱来自哪个配置文件，以及下一次普通提交实际使用的作者（AUTHOR）和提交者（COMMITTER）。添加或更换远程地址后，重新运行即可检查结果。

| 仓库的远程地址 | 默认署名 |
| --- | --- |
| `git@github.com:alice/app.git` | GitHub |
| `https://gitee.com/alice/app.git` | Gitee |
| 没有远程地址或未识别到平台 | 沿用已有 Git 配置 |
| 同时包含 GitHub 和 Gitee | 默认清空署名，避免误提交，需指定一个身份 |

## 在当前仓库开启自动检查

全局署名规则会自动适用于匹配的仓库。要给某个项目加上提交和推送检查，在该项目里运行一次：

```sh
gitme doctor --fix
```

这条命令安装缺少的 Hook、检查署名并尝试修复。只想查看问题时用 `gitme doctor`。Git 的多个 worktree 共享同一套仓库 Hook。

| 时机 | gitMe 的处理 |
| --- | --- |
| `post-checkout`、`post-merge` | 切换或合并后检查提交者，尝试修复旧配置，异常时提示 |
| `pre-commit` | 对照预期账号检查作者与提交者，不匹配时停止提交 |
| `pre-push` | 检查当前提交者配置和实际推送地址。单平台仓库推往另一平台时停止，双平台仓库明确选定署名后可向两边推送 |

**自动修复的范围**很窄。只有仓库直接设置的姓名和邮箱完整匹配另一套已知账号，且目标规则已经加载时，才会移除这两个本地覆盖项，让自动署名重新生效。提交前才发现这个问题时，Git 已经读取了旧身份，修复后需要重新提交。部分覆盖、自定义邮箱和环境变量不会被改写。

**已有 Hook 优先。** gitMe 不设置全局 `core.hooksPath`。如果项目使用 Husky 等自定义 Hook 目录，会跳过安装。默认目录里遇到同名脚本也会跳过该项，其他空位照常安装。跳过的检查不会自动执行，可用 `gitme doctor` 手动核对。安装时记录 gitMe 的绝对路径，移动或删除程序前请先卸载 Hook。

| 命令 | 作用 |
| --- | --- |
| `gitme hooks status` | 查看各项检查的安装状态 |
| `gitme hooks install` | 只安装缺少的 Hook |
| `gitme hooks uninstall` | 只移除与当前 gitMe 生成内容完全一致的脚本 |

这些检查不改写历史，也不逐条审核待推送的提交或在线验证 SSH。保留他人作者信息的操作可能触发严格的作者检查。全局停用后，未固定身份的仓库会跳过检查，Hook 文件仍保留。

## 常见场景

### 一个仓库推到两个平台

同一个提交推到两个平台，作者和邮箱都不会改变。在仓库里任选一条命令固定署名：

```sh
gitme use github
gitme use gitee
```

选择会保存在当前仓库。运行 `gitme use auto` 恢复自动匹配。SSH 登录仍按推送目标分别处理。

### 只修复一个平台的登录

```sh
gitme ssh github
gitme ssh gitee
```

运行 `gitme ssh` 可依次检查两个平台。若之前填错用户名或邮箱，用 `gitme setup github` 或 `gitme setup gitee` 更新对应账号。SSH 登录成功后，能否推送还取决于该账号对目标仓库的权限。

### SSH 验证成功，推送仍要求 HTTPS 凭据

用 `git remote -v` 查看地址。gitMe 不会自动改写原有 HTTPS 地址。要改用 SSH，复制平台仓库页提供的 SSH 地址，替换下面示例中的地址：

```sh
git remote set-url origin git@github.com:alice/app.git
```

### 署名与预期不同

规则读取所有 `remote.*.url`，匹配小写的 `github.com` 和 `gitee.com`，支持常见 HTTPS、`ssh://` 和 `git@主机:组织/仓库` 地址。自定义 SSH 别名、单独的 `pushurl` 和 URL 重写后的地址不参与匹配。

已有仓库级配置或环境变量可能覆盖其中一项署名，也可能覆盖双平台保护。先用 `gitme status` 查看实际值，再决定是否调整原配置。

## 配置位置与停用

| 位置 | 用途 |
| --- | --- |
| `~/.config/gitme/` | 两套身份、条件规则和按主机加载的 SSH 配置 |
| Git 全局配置 | `enable` 添加指向规则文件的引用，保留原有默认姓名和邮箱 |
| `~/.ssh/gitme_github`、`~/.ssh/gitme_gitee` | 需要时创建的专属私钥，对应公钥以 `.pub` 结尾 |
| `~/.ssh/config` | 自动配置时加入引用，修改已有文件前在同目录生成 `config.gitme-backup-*` 备份 |

- `gitme disable` 关闭全局自动署名。已固定身份的仓库可分别运行 `gitme use auto`。
- `gitme ssh github off` 或 `gitme ssh gitee off` 移除对应主机的 gitMe 规则，保留密钥文件和平台上登记的公钥。要撤销授权，请在对应平台删除公钥。

## 开发与测试

在项目根目录运行 `sh test.sh`。测试使用临时用户目录和真实 Git 仓库，覆盖提交署名、双平台冲突、配置恢复、SSH 账号识别、Hook 共存、自动修复与推送检查。平台登录响应由本地脚本模拟，无需真实账号。
