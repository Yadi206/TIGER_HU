# TIGER_HU v1.12

发布日期：2027-01-01

## 本版内容

- 只保留 `TIGER_HU` 一个预设，删除 `TIGER_HU_LQW` 及其安装脚本、文档引用。
- `TIGER_HU` 插件 23 条：在 PTC 组合基础上加入 `progress-updates`，使用当前 DSH 的 `tool-registry-ptc`。
- `03-src/` 支持两种 git 模式：本地 git（`git init`，发版自动提交）或提供远程地址（直接 clone，不自动提交，等指令再提交/推送）。
- 协作模式：第一次初始化项目目录前先用 `ask_user_question` 确认「常规 / 团队协作」，得到明确答复再动手；常规任务单 agent，不派 subagent、不用任务板。
- 进度播报：`progress-updates` 插件 + persona 中文规则（阶段 / 每 3–5 次工具调用 / 约 1 分钟），长命令后台跑并汇报，错误立即说明。
- DSH 工具使用规范（所有模型通用）：PTC 模式下用 `await tools.<name>({...})`，用 `inspect(...)` 输出（不要 `console.log`、不要顶层 `return`）；`ask_user_question` 只能在 `run_code` 里调用且问题纯文本；长命令用 `run_in_background` + `job_output`；调用前先读对口技能；`ToolCallError` 要 `try/catch`。
- 压缩参数：`thresholdRatio: 0.7`、`headroomTokens: 8192`、`retainRatio: 0.2`。
- 安装脚本 `install-preset.ps1` 只安装 `TIGER_HU`，可重复执行并自动备份；缺少 `ptc-runtime` 时补 15 分钟超时。

## 安装

```powershell
powershell -ExecutionPolicy Bypass -File .\install-preset.ps1
```

重启 DSH 后，新建会话选择 `TIGER_HU`。
