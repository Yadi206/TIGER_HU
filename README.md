# TIGER_HU

> **这是 DSH（DeepSeek Harness）的 agent 预设仓库，提供两个预设。**
> - `TIGER_HU`：复制自 DSH 自带的 `ptc` 组合，叠加项目目录约定，通用模式。
> - `TIGER_HU_LQW`：TIGER_HU 的本地千问变体，单任务串行、PTC 工具调用，面向 32–64K 上下文与慢速本地模型。

如果你在找一个可以直接装进 DSH、让新会话按固定目录结构与版本规则干活的东西，就是这里。安装方式是用本仓库的文件把预设写进 DSH 的 profile。

## 快速开始

```powershell
git clone https://github.com/Yadi206/TIGER_HU.git TIGER_HU
cd TIGER_HU
powershell -ExecutionPolicy Bypass -File .\install-preset.ps1
```

然后**重启 DSH**，新建会话时在预设里选择 **TIGER_HU**（通用）或 **TIGER_HU_LQW**（本地千问）。

脚本做的事：

1. 定位 `$DSH_HOME/profiles/<profile>/cordis.patch.yml`（默认 `%USERPROFILE%\.dsh\profiles\web\cordis.patch.yml`）；
2. 把 `presets/TIGER_HU.yml` 与 `presets/TIGER_HU_LQW.yml` 的预设条目追加进补丁层（已存在则跳过，不会重复追加）；
3. 把 `agent-preset-registry` 的 `selectedDefault` 指向 `TIGER_HU`；
4. 补丁层没有 `ptc-runtime` 时，把 `run_code` 超时放宽到 15 分钟（本地慢模型用）；
5. 每次改动前先备份成 `cordis.patch.yml.bak-<时间戳>`。

前置条件：DSH 至少启动过一次，profile 目录已经生成。

## 手动安装（不想跑脚本）

1. 打开 `%USERPROFILE%\.dsh\profiles\web\cordis.patch.yml`（把 profile 名换成你在用的那个）；
2. 把 [presets/TIGER_HU.yml](presets/TIGER_HU.yml) 与 [presets/TIGER_HU_LQW.yml](presets/TIGER_HU_LQW.yml) 的内容整段追加到文件末尾；
3. 找到该文件里 `agent-preset-registry` 的 `config`，把 `selectedDefault` 改成 `TIGER_HU`（没有这一项就按下面补）：

```yaml
- id: agent-preset-registry
  name: '@deepseek-ai/dsh-agent-preset-registry'
  config:
    default: standard
    selectedDefault: TIGER_HU
```

4. 本地慢模型再补一段 `run_code` 超时（没有 `ptc-runtime` 条目时才需要）：

```yaml
- id: ptc-runtime
  config:
    timeoutMs: 900000
    maxTimeoutMs: 900000
```

改完重启 DSH。

## 两个预设

| 预设 | 定位 | order | 适合 |
| --- | --- | --- | --- |
| `TIGER_HU` | 通用项目模式 | 5 | 要长期维护、需要版本流水与发布归档的项目；常规/团队协作可选 |
| `TIGER_HU_LQW` | 本地千问模式 | 6 | 本地 Qwen（32–64K 上下文、慢速/单槽位）：单任务串行，不派子 agent |

两个预设共用同一套 8 目录、VERSION、发版与 git 规则，插件行都是 22 条；差别在 persona、协作方式与输出预算。

### TIGER_HU（通用）

| 项 | 值 |
| --- | --- |
| `id` | `TIGER_HU` |
| `name` | `TIGER_HU 项目模式` |
| `description` | 按 8 个标准目录组织项目，版本号记在 VERSION 里自动流水，发布按 v大.小 归档；初始化目录前确认常规/团队协作模式；03-src 支持本地 git 或克隆远程仓库；工具与 ptc 组合一致。 |
| `order` | `5` |
| 插件行 | 22 条，与 PTC 一致 |

- **persona**：前缀沿用 `You are a coding agent powered by the {{model}} model.`；后缀是 TIGER_HU 的目录与版本约定（8 个目录、VERSION 规则、发版、`03-src` 的本地/远程 git 两种模式与提交规则、初始化前的常规/团队协作模式确认等）。
- **工具**：`pwsh`（Windows）/ `bash`（其他平台）、文件读写与搜索、job、schedule、skill、goal、todo、web、present、ask_user_question、subagent 与 subagent_fork。
- **分组**：`planning`（plan-mode）、`compaction`（压缩与工具结果修剪）、`delegation`（子代理，`workflow-ptc` 与 `tool-workflow` 默认关闭）。
- **工具呈现**：`tool-presentation` 用 `mode: ptc`，与 PTC 一致。

### TIGER_HU_LQW（本地千问）

| 项 | 值 |
| --- | --- |
| `id` | `TIGER_HU_LQW` |
| `name` | `TIGER_HU_LQW 本地千问模式` |
| `description` | 与 TIGER_HU 相同的 8 目录 / 版本号 / 发版约定，但针对本地 Qwen3.6-35B-A3B 定制了工具调用与输出预算规则，避免 max-tokens 截断和乱造接口。 |
| `order` | `6` |
| 插件行 | 22 条，与 TIGER_HU 相同 |

- **persona**：单任务串行、不派生多 agent；初始化只建 8 目录 + `VERSION` + `PROJECT-STRUCTURE.md`，不生成 TEAM.md / DEVMODE.yml / 团队模板；自测硬性要求 `py_compile`、`pip install -r requirements.txt`、Qt offscreen 冒烟；工具只用 `tools.read` / `tools.write` / `tools.pwsh` / `tools.glob` / `tools.grep`；有上下文与输出预算规则。
- **压缩参数**：两个预设都启用 `thresholdRatio: 0.7`、`headroomTokens: 8192`、`retainRatio: 0.2`。
- **run_code 超时**：配合 profile 里的 `ptc-runtime` 15 分钟超时（安装脚本会补）。

想改行为，编辑对应文件里的 `config.plugins`，再跑一次 `install-preset.ps1`（会跳过已存在的预设条目，所以要先从 profile 里删掉旧的 `preset-*` 块）。

## 模式说明

TIGER_HU 改变的是**会话开始时就固定的规则**，不是模型本身。它和 PTC 的差别在 persona 后缀与压缩参数：persona 后缀多了一段项目约定，compaction 设了 `0.7 / 8192 / 0.2`；工具集、工具呈现方式、计划/委派分组与 PTC 一致。

| 维度 | PTC（基底） | TIGER_HU |
| --- | --- | --- |
| 插件行 | 22 条 | 22 条，完全相同 |
| 压缩参数 | 默认 | `thresholdRatio: 0.7` / `headroomTokens: 8192` / `retainRatio: 0.2` |
| 工具呈现 | `mode: ptc` | 同 |
| persona 前缀 | `You are a coding agent powered by the {{model}} model.` | 同 |
| persona 后缀 | 无 | 8 目录约定 + VERSION 流水 + 发版规则 + `03-src` 两种 git 模式 + 初始化前的协作模式确认 |

写进后缀的规则，共 8 条：

1. **新建项目才建目录**：新建项目（或说「建个工程」）时，先确认协作模式再建 8 个目录；对已有项目不动它的目录，也不擅自新建、移动、重排。
2. **只建目录，不造内容**：常规模式下，除 `03-src` 的 git 初始化/克隆和 `00-standards` 的 `VERSION`、`PROJECT-STRUCTURE.md` 外，不写 README、`.gitkeep`、示例文件之类的占位物。
3. **结构必须落文档**：创建后把目录树、各目录用途、版本号规则、发版与 git 规则写进 `00-standards/PROJECT-STRUCTURE.md`。
4. **版本号自动流水**：`00-standards/VERSION` 只存一行「大.小」；每次任务级修改把小数位 +1，并在回复里报当前版本；**大版本必须你确认**才能动。
5. **发版可追溯**：按当前版本建 `05-release/v<大>.<小>/`，旧版本保留不覆盖；同名目录已存在时先确认再动。
6. **标准优先**：`00-standards/` 里的约定覆盖其他说法。
7. **git 两种模式**：没给仓库地址时 `03-src/` 只做 `git init`（本地 git），发版时直接提交本地代码；给了仓库地址时把该仓库克隆进 `03-src/`（远程 git），发版不自动提交，等你明确发出提交指令再提交。
8. **协作模式先确认**：第一次初始化项目目录时先问「常规还是团队协作」，得到明确答复再动手；没确认前不建目录、不写文件、不执行 git。常规模式单 agent 完成任务、不派 subagent、不用任务板；团队协作模式才按 `TEAM.md` 的多 agent 流水线与共享任务板执行。

### TIGER_HU_LQW 的差别

- **单任务串行**：不派子 agent、不用 `team_task_*`；项目里即使已有 `TEAM.md` / `DEVMODE.yml`，也按单任务处理。
- **初始化更轻**：只建 8 目录 + `VERSION` + `PROJECT-STRUCTURE.md`，不生成 TEAM.md、DEVMODE.yml、04-templates 下的团队模板或多角色 AGENTS.md。
- **自测是硬性环节**：`python -m py_compile`、`pip install -r requirements.txt`、GUI 用 `QT_QPA_PLATFORM=offscreen` 冒烟，失败先修再交。
- **工具只用 tools**：`tools.read` / `tools.write` / `tools.pwsh` / `tools.glob` / `tools.grep`；`run_code` 直接写语句，别包 `async () => ({...})`。
- **上下文预算**：不整读大文件，`grep` 定位 + `read` 分段；长回复标注「未完」分轮。

**适合**：要长期维护、需要版本流水与发布归档的项目；多人按同一套目录协作。
**不适合**：一次性脚本、已经有既定结构且不打算改的仓库——这时它只会守着规则不动你的目录，收益有限。

## 如何使用

1. 按上面的「快速开始」装好预设，重启 DSH。
2. 新建会话时把预设选成 **TIGER_HU**（通用）或 **TIGER_HU_LQW**（本地千问）。模式在会话创建时固定，中途换模式要新开会话。
3. 之后正常对话即可，规则会自动生效。

常见起手式：

| 你想要的 | 直接说 | 它会做什么 |
| --- | --- | --- |
| 起一个新项目 | 「新建项目 my-app」 | 先问采用常规还是团队协作；常规则建 8 个目录、写 `VERSION` 为 1.0、写 `PROJECT-STRUCTURE.md`、在 `03-src` 里 `git init`，然后概述结构 |
| 起一个新项目并接远程仓库 | 「新建项目 my-app，代码仓库是 https://…/my-app.git」 | 先问协作模式；常规则建 8 个目录并把该仓库克隆到 `03-src`（不做本地 `git init`），之后发版不自动提交 |
| 起一个团队协作项目 | 「新建项目 my-app，用团队协作模式」 | 用 `devteam-init` 初始化 TEAM.md、DEVMODE.yml、AGENTS.md 与 04-templates，之后按团队流水线执行 |
| 在现有项目上改东西 | 「在 03-src 里加一个登录接口」 | 改代码，完成后把 `VERSION` 小版本 +1 并告诉你当前版本 |
| 发一个版本 | 「发布 1.3」 | 建 `05-release/v1.3/` 并放入发布物，旧版本不动；本地 git 会自动提交代码，远程 git 只发文件 |
| 提交远程仓库的代码 | 「提交代码」/「推送到远端」 | 远程 git 模式下才需要：按指令提交，要求推送时再 push |

想确认自己确实在这个模式里，可以问一句「复述你的项目目录约定」，或者看项目根目录有没有那 8 个目录和 `00-standards/VERSION`。

## 附带：项目骨架脚手架（可选）

预设负责「怎么干活」，脚手架负责「目录长什么样」。想直接得到一份符合约定的项目：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

它会创建 8 个目录、写入 `00-standards/VERSION`，并在 `03-src/` 内执行 `git init`。可重复执行，不覆盖已有内容。

如果要接已有的远程仓库，把代码仓库地址传给同一个脚本，它会把该仓库直接克隆进 `03-src/`，不再做本地 `git init`：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -GitUrl https://github.com/you/my-app.git
```

`03-src/` 里已有内容时脚本一律跳过，不会覆盖。

这只是**常规模式**的骨架。团队协作模式请让 agent 用 `devteam-init` 技能初始化，它会额外生成 `TEAM.md`、`DEVMODE.yml`、`AGENTS.md` 与四份产出模板。

```
TIGER_HU/
├── 00-standards/     本项目的开发标准与版本号
├── 01-tmp/           临时文件与一次性测试脚本
├── 02-output/        任务产出的文件
├── 03-src/           正式代码（本地 git 仓库，或克隆的远程仓库）
├── 04-templates/     模板文件
├── 05-release/       发布的正式文件
├── 06-references/    参考应用
└── 07-tasks/         用户写的任务说明
```

| 目录 | 用途 |
| --- | --- |
| `00-standards/` | 编码规范、命名与目录约定、评审与验收要求、流程说明，以及 `VERSION`。其中的约定优先于其他目录。 |
| `01-tmp/` | 临时文件与一次性测试脚本，可随时清理。 |
| `02-output/` | 生成的报表、文档、中间结果。 |
| `03-src/` | 正式源码。未给仓库地址时为本地 git 仓库；给了地址时直接克隆该远程仓库到本目录。 |
| `04-templates/` | 模板文件，供创建参考应用时使用。 |
| `05-release/` | 每次发布放进 `05-release/v<大>.<小>/`，旧版本保留不覆盖。 |
| `06-references/` | 通过模板创建需求的那类应用的实现，不是输入资料。 |
| `07-tasks/` | 用户撰写的任务说明。 |

## 版本号规则

- 版本文件是 `00-standards/VERSION`，只存一行「大.小」，例如 `1.3`。
- 新项目从 `1.0` 开始（`install.ps1` 在文件缺失时写入）。
- **小版本自动流水**：每完成一次任务级修改（代码、文档、目录或标准），小版本 +1。
- **大版本必须由人确认**：确认后大版本 +1、小版本归 0（如 1.7 → 2.0）。

## 发版规则

- 按当前 `VERSION` 建 `05-release/v<大>.<小>/`，把发布物放进去。
- 旧版本目录保留，不覆盖、不删除。
- 目标目录已存在时先确认版本号。
- 发版时的代码提交按 `03-src/` 的 git 模式区分：
  - **本地 git**（`03-src/` 无 remote）：直接提交 `03-src/` 的代码，不用你额外下指令；没有改动就跳过。
  - **远程 git**（`03-src/` 有 remote）：不自动提交，等你说「提交」再提交；说「推送」再 push。只发版不提交时，回复里会提示代码尚未提交。

## 03-src 的 git 模式

| 模式 | 初始化方式 | 发版时 |
| --- | --- | --- |
| 本地 git（默认） | 未提供仓库地址：在 `03-src/` 内 `git init`，不配 remote | 自动提交 `03-src/` 的代码 |
| 远程 git | 提供了仓库地址：直接把该仓库克隆到 `03-src/`，不做本地 `git init` | 不自动提交，等用户发出提交指令 |

- 模式不写标记文件，以 `03-src/` 是否配置了 remote 判断（`git -C 03-src remote` 有输出即远程 git）。
- 克隆失败时 `03-src/` 保持为空并如实报告原因，不回退成 `git init`，也不自行更换地址。
- 只操作 `03-src/` 自己的仓库：不配新的 remote、不改全局 git 配置；提交身份从 `00-standards/git-accounts.json` 读取。

## 协作模式（常规 / 团队）

第一次初始化项目目录时，agent 会先问采用哪种模式，得到明确答复后才动手；没得到明确答复就不建目录、不写文件、不执行 git。

| 模式 | 初始化产物 | 后续任务 |
| --- | --- | --- |
| 常规模式（默认） | 8 个目录 + `VERSION` + `PROJECT-STRUCTURE.md` + `03-src` 的 git | 单 agent 直接完成，不派 subagent、不用任务板 |
| 团队协作模式 | 常规产物之外，另加 `00-standards/TEAM.md`、`00-standards/DEVMODE.yml`、项目级 `AGENTS.md`、`04-templates/` 的 REQ/PLAN/VERIFY/SEC/TASK | 按 `TEAM.md` 的多 agent 流水线与共享任务板执行（编排/需求/拆解/开发/验证/安全） |

- 团队协作模式优先用 `devteam-init` 技能初始化；没有该技能时按 `00-standards` 的团队规范生成，缺模板就说明，不自造模板。
- 团队协作需要会话开启 Team 模式（模型与推理等级菜单里的「使用智能体团队」）；没开启时 agent 会提示你打开，不会假装已启用。
- 已有项目不再询问：有 `00-standards/DEVMODE.yml` 或 `00-standards/TEAM.md` 就是团队协作模式，否则是常规模式。
- 常规任务（改代码、修 bug、文档、目录整理、发版）默认单 agent 完成，不派 subagent、不用任务板；只有确实需要多角色协作的任务才走团队流程。

## 仓库内容

```
TIGER_HU/
├── README.md                 本文件
├── install-preset.ps1        把 agent 预设装进 DSH profile
├── install.ps1               生成项目骨架目录（可传 -GitUrl 克隆代码仓库）
├── presets/TIGER_HU.yml      agent 预设定义（通用，复制自 ptc）
├── presets/TIGER_HU_LQW.yml  本地千问预设定义（单任务串行）
├── 00-standards/
│   ├── PROJECT-STRUCTURE.md  目录与流程的详细约定
│   └── VERSION               版本号
└── .gitignore
```

## 常见问题

**装完没看到预设？** 先确认重启过 DSH；再检查 `cordis.patch.yml` 里是否有 `preset-TIGER_HU` / `preset-TIGER_HU_LQW` 和 `selectedDefault: TIGER_HU`。

**会不会覆盖我原来的配置？** 脚本做四件事：追加两个预设、改 `selectedDefault`、必要时补 `ptc-runtime` 超时、备份原文件。不会删你的条目。

**两个预设怎么选？** 通用开发选 `TIGER_HU`；本地 Qwen（32–64K 上下文、慢速、单槽位）选 `TIGER_HU_LQW`，它不会派子 agent，输出和压缩预算更保守。

**为什么 LQW 不生成团队文件？** 它是单任务串行模式，团队流水线会引入多角色与额外上下文，本地小模型扛不住；即使项目里已有 `TEAM.md` / `DEVMODE.yml`，LQW 也按单任务处理。

**`run_code` 报 `Expected ',', got 'ident'`？** 这是 PTC 模式下模型生成的 TypeScript 少了逗号（多行对象/参数列表最常见），不是沙箱问题。让 agent 补逗号重写；如果频繁出现，把该预设的 `tool-presentation` 改成 `mode: native`，模型直接调工具，不再生成 TS。

**放宽 `run_code` 超时会影响别的预设吗？** 会，`ptc-runtime` 是 profile 级配置；不需要 15 分钟就从补丁层删掉那段。

**为什么仓库里没有那 8 个空目录？** git 不跟踪空目录，所以由 `install.ps1` 创建。

**03-src 会自动提交代码吗？** 看模式：本地 git（没配 remote）发版时自动提交；远程 git（克隆来的仓库）不自动提交，等你明确说「提交」才提交，「推送」才 push。

**`install.ps1 -GitUrl` 会不会覆盖已有代码？** 不会。`03-src/` 里已经有内容时脚本直接跳过；克隆失败时保持 `03-src/` 为空并报错，不会退回本地 `git init`。

**为什么现在不默认走团队模式？** 团队流水线要养多个角色，常规改动单 agent 更快；只有初始化时明确选了团队协作（或项目里已有 `DEVMODE.yml` / `TEAM.md`）才按团队流程走。

**凭据文件会不会被传上去？** 不会，`00-standards/git-accounts.json` 已被 `.gitignore` 排除。

更完整的项目约定见 [00-standards/PROJECT-STRUCTURE.md](00-standards/PROJECT-STRUCTURE.md)。
