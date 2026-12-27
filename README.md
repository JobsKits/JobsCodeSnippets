# <span id="前言">Xcode@CodeSnippets</span>

![Editor Xcode](https://img.shields.io/badge/editor-Xcode-0369a1) ![Collection Code Snippets](https://img.shields.io/badge/collection-Code%20Snippets-0369a1)

![Jobs出品，必属精品](https://picsum.photos/1500/400)

<!-- jobs-toc:start -->
<!-- jobs-toc:source {"v":2,"token":"[toc]"} -->
<details>
<summary>📚 目录（点击展开 / 收起）</summary>

- [🔥 前言](#jobs-toc-heading-1)
- [一、背景介绍](#jobs-toc-heading-2)
- [二、使用方式](#jobs-toc-heading-3)
  - [2.1、在配置仓拉取并注入](#pull-and-inject)
  - [2.2、在运行态检查、提交和推送](#runtime-publish)
  - [2.3、手动检查片段](#jobs-toc-heading-6)
- [三、实际目录结构](#repository-layout)
  - [3.1、配置子仓与远端地址](#jobs-toc-heading-8)
- [四、安装脚本](#repository-script-flows)
  - [【MacOS】💉双击安装JobsCodeSnippets.command](#jobs-toc-heading-10)

</details>
<!-- jobs-toc:end -->

## <span id="jobs-toc-heading-1" data-jobs-toc="v2">🔥 前言</span><!-- jobs-toc:heading-end -->

> 当前总行数：71（有效行，不计空行、以 # 开头的行和代码围栏行，代码正文计入）

[**JobsCodeSnippets 官网**](https://jobskits.github.io/JobsCodeSnippets/) · [本地打开官网](./.官网/index.html)

[拉取与注入](#pull-and-inject) · [运行态提交](#runtime-publish) · [实际目录结构](#repository-layout) · [安装脚本](#repository-script-flows) · [备份与恢复](./【MacOS】💉双击安装JobsCodeSnippets.command/README.md#rollback)

---

[**Xcode**](https://developer.apple.com/xcode) 把新建和修改的片段写在当前用户的 `CodeSnippets` 目录。**只在配置仓拉取，只在运行态提交和推送。** 两处使用同一个远程仓库，各自拥有独立的 [**Git**](https://git-scm.com/) 历史副本、索引和工作区。

## <span id="jobs-toc-heading-2" data-jobs-toc="v2">一、背景介绍 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

- 实操发现，由于 **Xcode** 自身的功能不足，导致我们经常在重写一些系统父类方法时容易忘了调用 `super`，从而出现一些很难排查的诡异bug；
- **Xcode** 虽然有模糊匹配的代码提醒，但代码提醒只能帮你写方法名，而**code snippets** 还可以帮你填充一些默认的方法实现，或者直接移动光标到方法体内，省去几次光标操作；
- 一些常用的写法本身语法可能比较复杂，难以记忆，例如：实现一个类的单例、使用 `swizzle` 来重写系统控件的方法、block 在不同地方的语法不同等；
- 一些代码本身看似简单，但由于特别常用，所以使用 **code snippets** 可以大大节省时间；
- <font color=red>**特别鸣谢**</font>：[**QMUI_iOS_CodeSnippets**](https://github.com/QMUI/QMUI_iOS_CodeSnippets.git)

## <span id="jobs-toc-heading-3" data-jobs-toc="v2">二、使用方式 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

| 位置 | 日常操作 |
| --- | --- |
| `JobsConfigOS/【MacOS】🍎JobsCodeSnippets` | 拉取 `main` 后，从这里运行[安装器](./【MacOS】💉双击安装JobsCodeSnippets.command/README.md)。 |
| `~/Library/Developer/Xcode/UserData/CodeSnippets` | 在 Xcode 中编辑片段。在这里维护根 `README.md` 和脚本，检查差异、提交并推送。 |

```mermaid
flowchart LR
    R["远端 main"] -->|仅快进拉取| C["JobsConfigOS 配置子仓"]
    C -->|本地注入| X["Xcode 运行态"]
    X -->|人工提交并推送| R
```

### 2.1、<span id="pull-and-inject">在配置仓拉取并注入</span> <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a>

**已有运行态时，先检查片段是否已发布。** 如果 Xcode 中还有未提交的编辑或未推送的提交，先按[运行态发布流程](#runtime-publish)处理。更新安装器本身时，也要等运行态的脚本和说明推送成功，配置仓拉取后才能用到新版。

在配置子仓根目录核对当前分支为 `main`、工作区干净、远端与运行态一致。以下以已配置的 `码云` 为例，其他机器按 `git remote -v` 显示的实际名称选择已发布的线路。

```shell
git status --short --branch
git remote -v
```

核对后再执行。拉取失败时，`&&` 会阻止安装器继续运行。

```shell
git pull --ff-only 码云 main &&
  /bin/zsh './【MacOS】💉双击安装JobsCodeSnippets.command/【MacOS】💉双击安装JobsCodeSnippets.command'
```

如果快进失败，先核对两边的独有提交，保留本地工作并处理分叉后再继续。不要切换为强制覆盖。

也可以在拉取成功后双击配置仓中的同名脚本。核对来源和目标，按回车确认。安装器从磁盘读取当前工作文件，连同根 `README.md`、安装脚本及独立 Git 数据一起注入当前用户的运行目录。运行态中的同名脚本不能向自身注入。

### 2.2、<span id="runtime-publish">在运行态检查、提交和推送</span> <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a>

用 [**Sourcetree**](https://www.sourcetreeapp.com/) 打开运行态根目录。先核对仓库位置，再检查未跟踪文件、工作区和暂存区，避免漏掉新建的片段或根 `README.md`。

```shell
runtime=~/Library/Developer/Xcode/UserData/CodeSnippets
git -C "$runtime" rev-parse --show-toplevel --absolute-git-dir
git --no-optional-locks -C "$runtime" status --short --branch
git --no-optional-locks -C "$runtime" diff --stat
git --no-optional-locks -C "$runtime" diff --cached --stat
git -C "$runtime" remote -v
```

- 在运行态逐项暂存需要发布的文件。含 `[toc]` 的文档请整文件暂存，再按[目录过滤器说明](./.jobs-markdown-toc/README.md)检查生成结果。
- 审阅并提交后，从运行态将本地 `main` 普通推送到所选远端的 `main`。如果两条线路都要发布，确认它们指向同一个最终提交。
- 若推送被拒绝，先核对双方独有提交和文件差异。不要强推、改从配置仓推送或用重新注入覆盖未发布的工作。

### <span id="jobs-toc-heading-6" data-jobs-toc="v2">2.3、手动检查片段 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

- 打开 Xcode 用户数据目录，确认每个 `.codesnippet` 文件直接位于 `CodeSnippets` 根目录。首次安装前该目录可能尚未创建。不要在里面再套一层 `JobsCodeSnippets`。

  ```shell
  open ~/Library/Developer/Xcode/UserData
  ```

  ![CodeSnippets 根目录中的片段与独立 Git 目录](./assets/image-20240629115031438.png)

- 如果 Xcode 尚未显示片段，先保存工作，再手动重启 Xcode。
- [**Objective-C**](https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/ProgrammingWithObjectiveC/Introduction/Introduction.html) 的 0 / 1 入参普通功能方法使用 `Jobs@FunctionalBlock`。系统、协议、selector 等固定 ABI 入口使用 `Jobs@FixedABIBlock`，保留原 selector 的薄 trampoline 并把内核收入 `jobsXxx` Block 门面。
- 两个片段都要求预先通过双通道导入 `JobsBlock` 和 `JobsDefines.h`，实例 Block 统一使用 `@jobs_weakify(self)` / `@jobs_strongify(self)`。

## 三、<span id="repository-layout">实际目录结构</span> <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a>

```text
【MacOS】🍎JobsCodeSnippets/
├── *.codesnippet                          # Xcode 直接读取的片段
├── README.md / LICENSE / icon.png
├── assets/                                # 文档截图
├── .gitattributes / .jobs-markdown-toc/   # 目录过滤器、清单和使用说明
└── 【MacOS】💉双击安装JobsCodeSnippets.command/
    ├── 【MacOS】💉双击安装JobsCodeSnippets.command
    └── README.md
```

### <span id="jobs-toc-heading-8" data-jobs-toc="v2">3.1、配置子仓与远端地址 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

`JobsConfigOS` 的 `.gitmodules` 用 `path` 指定本地目录，用 `url` 指定实际克隆地址。因 [**GitHub**](https://github.com) 和 [**Gitee**](https://gitee.com) 上的仓名不同，父仓登记了完整的 Gitee 地址。

```ini
[submodule "🍎JobsCodeSnippets"]
    path = 【MacOS】🍎JobsCodeSnippets
    url = https://gitee.com/JobsGo/jobs-code-snippetsJobsCodeSnippets.git
    branch = main
```

| 父仓地址 | 首次检出时按登记解析的子仓地址 |
| --- | --- |
| `git@github.com:JobsKits/JobsConfigOS.git` | `https://gitee.com/JobsGo/jobs-code-snippetsJobsCodeSnippets.git` |
| `git@gitee.com:JobsGo/JobsConfigOS.git` | `https://gitee.com/JobsGo/jobs-code-snippetsJobsCodeSnippets.git` |

以上假设没有本地地址覆盖，且子仓能提供父仓固定的提交。已有副本以各自的 `git remote -v` 为准。这里的 `GitHub` 和 `码云` 分别指向 `git@github.com:JobsKits/JobsCodeSnippets.git` 和 `git@gitee.com:JobsGo/jobs-code-snippetsJobsCodeSnippets.git`，安装器沿用实际配置。

## 四、<span id="repository-script-flows">安装脚本</span> <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a>

### <span id="jobs-toc-heading-10" data-jobs-toc="v2">[【MacOS】💉双击安装JobsCodeSnippets.command](./【MacOS】💉双击安装JobsCodeSnippets.command/【MacOS】💉双击安装JobsCodeSnippets.command)</span><!-- jobs-toc:heading-end -->

> **目的** 将配置子仓中已拉取的代码片段、配套文档和仓库历史离线注入当前用户的 Xcode 运行态。

- 阅读自述，核对来源和目标，按回车继续或用 `Ctrl+C` 取消。
- 校验来源及运行态。任一侧有已暂存的修改、目标存在符号链接或非空目标缺少独立仓库时停止。运行态存在不同的本地修改或当前分支独有提交时，也会停止。
- 生成带独立 `.git/` 目录的副本并校验。配置子仓的 `.git` 可能只是指向父仓元数据的文件，直接复制可能导致目标路径失效或两个工作区误用同一索引。
- 替换已有目录时保留完整旧副本。安装器不会联网、提交、推送、修改全局 Git 配置或强制重启 Xcode。需要撤回时，从配置仓按[恢复说明](./【MacOS】💉双击安装JobsCodeSnippets.command/README.md#rollback)操作。

**终端配色保护**　独立运行时，支持完整保存与恢复配色的交互终端临时使用黑底白字及统一强调色。正常结束、失败或可捕获中断后恢复进入前的配色，不修改终端全局偏好或 Shell 启动配置。不支持完整保护、无交互终端、`NO_COLOR`、既有纯文本模式和 Sourcetree 场景不切换配色，并沿用纯文本输出约定。强制终止（如 `kill -9`）无法由脚本自身保证恢复，请使用运行时显示的独立恢复入口。

<a id="🔚" href="#前言" style="font-size:17px; color:green; font-weight:bold;">我是有底线的➤点我回到首页</a>
