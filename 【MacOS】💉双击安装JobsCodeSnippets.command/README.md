# `【MacOS】💉双击安装JobsCodeSnippets.command`

![Jobs出品，必属精品](https://picsum.photos/1500/400)

<!-- jobs-toc:start -->
<!-- jobs-toc:source {"v":2,"token":"[toc]"} -->
<details>
<summary>📚 目录（点击展开 / 收起）</summary>

- [🔥 前言](#%E5%89%8D%E8%A8%80)
- [一、入口与目录](#jobs-toc-heading-2)
- [二、只读验证](#jobs-toc-heading-3)
  - [2.1、何时停止注入](#jobs-toc-heading-4)
- [三、执行注入](#jobs-toc-heading-5)
  - [3.1、检查安装结果](#jobs-toc-heading-6)
- [四、恢复注入前的状态](#rollback)

</details>
<!-- jobs-toc:end -->

---

## 🔥 <span id="前言">前言</span>

> 当前总行数：42（有效行，不计空行、以 # 开头的行和代码围栏行，代码正文计入）

从 `JobsConfigOS` 下的配置子仓，把片段、根 `README.md` 和独立的 [**Git**](https://git-scm.com/) 仓库注入当前用户的 [**Xcode**](https://developer.apple.com/xcode) 运行目录。**配置仓只拉取，运行态负责编辑、提交和推送。** 日常顺序见[上级工程说明](../README.md#pull-and-inject)。

## <span id="jobs-toc-heading-2" data-jobs-toc="v2">一、入口与目录 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

| 位置 | 作用 |
| --- | --- |
| [安装脚本](./【MacOS】💉双击安装JobsCodeSnippets.command) 所在目录的上一级 | 从脚本实际路径定位配置仓，只读该工作树。移动仓库时保留同名包装目录和相对层级。 |
| `~/Library/Developer/Xcode/UserData/CodeSnippets` | 当前用户的运行态。根目录直接存放片段和 `README.md`，`.git/` 独立于配置仓。 |
| `UserData` 下的 `.JobsCodeSnippets.XXXXXXXX` | 本次注入记录。替换已有目录时，`previous/` 保存旧运行态。目标原先不存在时没有旧目录。 |

## <span id="jobs-toc-heading-3" data-jobs-toc="v2">二、只读验证 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

在 [**MacOS**](https://www.apple.com/macos/) 的交互终端中使用系统 zsh 和 Git，缺少 Git 时先安装 Xcode Command Line Tools。启用[文档目录过滤器](../.jobs-markdown-toc/README.md)时还需要可用的 [**Node.js**](https://nodejs.org) 20 或更新版本。

在本 README 所在目录检查脚本语法、来源、分支及未提交内容。语法检查不会注入文件。

```shell
/bin/zsh -n './【MacOS】💉双击安装JobsCodeSnippets.command'
git rev-parse --show-toplevel --absolute-git-dir
git --no-optional-locks status --short --branch
git remote -v
```

如果上面显示的是 Xcode 运行目录，切换到配置仓再执行安装。脚本拒绝从运行目录向自身注入。

### <span id="jobs-toc-heading-4" data-jobs-toc="v2">2.1、何时停止注入 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

- 配置仓必须处于正常分支且跟踪根 `README.md`。缺少已跟踪的源文件、路径包含符号链接、根目录没有可用的片段或片段格式校验失败时停止。
- 任一侧有已暂存的修改、未解决的冲突、未完成的合并或变基、特殊索引标记、Git 锁或符号链接时，先处理原有状态。浅仓、稀疏检出、共享对象库和关联工作树不适用。
- 目标可以不存在或为空。非空目录必须有自己的 `.git/`，不能依赖子模块指针或外部工作树绑定。目标目录或内容中有符号链接、特殊文件时停止。
- 已有运行仓与配置仓当前分支不同、同名远端地址冲突、运行态当前分支含独有提交或引用无法安全更新时，保留原目录。运行态存在未提交修改、未跟踪或忽略文件时，只有两边版本与工作文件完全一致才允许重复注入。

## <span id="jobs-toc-heading-5" data-jobs-toc="v2">三、执行注入 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

- 在配置仓确认已[快进拉取](../README.md#pull-and-inject)需要的版本。脚本读取已跟踪文件的磁盘内容及根目录新增、未被忽略的 `.codesnippet`，其他未跟踪文件不随注入复制。已跟踪文件的未暂存编辑会跟随注入，日常建议从干净的配置仓执行。
- 保存 Xcode 中的工作，暂停两边的编辑及 Git 操作。在配置仓双击脚本，或在脚本所在目录执行以下命令。核对来源和目标后直接按回车确认，输入其他内容重问，按 `Ctrl+C` 取消。

  ```shell
  /bin/zsh './【MacOS】💉双击安装JobsCodeSnippets.command'
  ```

- 安装器在本机准备独立副本，复制工作文件、分支、历史、标签及远端配置，保留运行态独有的配置和钩子。它不会照搬子模块的 `.git` 指针，不修改全局配置，不提交或推送，也不会重启 Xcode。
- 副本校验通过后，安装器再次核对源文件及运行态。发现并发改动就停止。替换时保留原目录，切换失败且目标位置仍为空时尝试恢复原目录。
- 记下终端输出的记录目录和日志路径。日志位于系统临时目录，文件名形如 `JobsCodeSnippets.XXXXXXXX.log`。

### <span id="jobs-toc-heading-6" data-jobs-toc="v2">3.1、检查安装结果 <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a></span><!-- jobs-toc:heading-end -->

在配置仓的脚本目录执行。两边的 `HEAD` 应一致，运行态的 Git 目录应位于 `CodeSnippets/.git`。检查远端及工作区，`cmp` 返回零表示两份根文档逐字节相同。

```shell
runtime=~/Library/Developer/Xcode/UserData/CodeSnippets
git rev-parse HEAD
git -C "$runtime" rev-parse HEAD
git -C "$runtime" rev-parse --absolute-git-dir
git -C "$runtime" remote -v
git --no-optional-locks -C "$runtime" status --short --branch
cmp ../README.md "$runtime/README.md"
```

## 四、<span id="rollback">恢复注入前的状态</span> <a href="#前言" style="font-size:17px; color:green;"><b>🔼</b></a> <a href="#🔚" style="font-size:17px; color:green;"><b>🔽</b></a>

**恢复只适用于注入后未经改动的运行态。** 安装器同时核对工作文件、权限、所有者与 `.git/` 数据。即使正文未变，Git 客户端刷新索引或抓取远端引用后，校验也可能失败。上面的只读检查用 `--no-optional-locks` 避免刷新索引。

回到配置仓的脚本目录，在 zsh 执行以下命令。按提示粘贴本次记录目录的绝对路径，不要选择其中的 `previous/`。核对来源、目标和记录目录后，直接按回车确认。

```shell
read -r 'record?请粘贴记录目录的绝对路径并按回车 ' &&
  /bin/zsh './【MacOS】💉双击安装JobsCodeSnippets.command' --rollback "$record"
```

- 校验通过后，当前运行态移入记录目录的 `rolled-back/`。若注入前已有目录，安装器将 `previous/` 移回原位。若原来没有目录，恢复后 `CodeSnippets` 目录不再存在。
- 记录无效、已恢复、原备份不完整或当前运行态有变化时停止。先检查[运行态差异](../README.md#runtime-publish)和日志，保留现有工作，不要手工删除片段或移动 `.git` 指针。恢复只影响本机，已推送的提交不变。

<a id="🔚" href="#前言" style="font-size:17px; color:green; font-weight:bold;">我是有底线的➤点我回到首页</a>
