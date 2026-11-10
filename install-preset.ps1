# TIGER_HU 预设安装脚本
# 作用：把 presets/TIGER_HU.yml 与 presets/TIGER_HU_LQW.yml 两个 agent 预设写进
#       DSH 的 profile 补丁层，把 agent-preset-registry 的 selectedDefault 指向
#       TIGER_HU，并按本地慢模型的需要放宽 ptc-runtime 的 run_code 超时。
# 用法：powershell -ExecutionPolicy Bypass -File .\install-preset.ps1
# 前置：DSH 至少启动过一次（已生成 profiles/<profile>/cordis.patch.yml）。
# 可重复执行：已存在的预设条目不会重复追加；每次都会先备份。

$ErrorActionPreference = 'Stop'
$nl = "`n"

$dshHome = if ($env:DSH_HOME) { $env:DSH_HOME } else { Join-Path $env:USERPROFILE '.dsh' }
$profileName = if ($env:DSH_PROFILE) { $env:DSH_PROFILE } else { 'web' }
$profileDir = Join-Path $dshHome (Join-Path 'profiles' $profileName)
$patchPath = Join-Path $profileDir 'cordis.patch.yml'
$fragmentPaths = @(
    (Join-Path $PSScriptRoot 'presets\TIGER_HU.yml'),
    (Join-Path $PSScriptRoot 'presets\TIGER_HU_LQW.yml')
)

foreach ($fragmentPath in $fragmentPaths) {
    if (-not (Test-Path $fragmentPath)) { throw "找不到预设文件：$fragmentPath" }
}

if (-not (Test-Path $patchPath)) {
    New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
    $header = @(
        '# Your patch layer for this dsh profile, applied after every bundle layer:',
        '# a top-level YAML array of loader patch entries (id-targeted config',
        '# overrides, disables, and insert lists; `!!js` expressions allowed).',
        ''
    ) -join $nl
    [System.IO.File]::WriteAllText($patchPath, $header + $nl, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "已创建补丁层：$patchPath"
}

$utf8 = New-Object System.Text.UTF8Encoding($false)
$text = [System.IO.File]::ReadAllText($patchPath, $utf8)

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$backup = "$patchPath.bak-$stamp"
Copy-Item $patchPath $backup
Write-Host "已备份到：$backup"

foreach ($fragmentPath in $fragmentPaths) {
    $fragment = [System.IO.File]::ReadAllText($fragmentPath, $utf8)
    $fragment = $fragment.Replace("`r`n", "`n")
    $match = [regex]::Match($fragment, '(?m)^[ \t]*- id: (preset-[A-Za-z0-9_-]+)[ \t]*\r?$')
    if (-not $match.Success) { throw "预设文件里没有找到 preset id：$fragmentPath" }
    $presetId = $match.Groups[1].Value
    $pattern = '(?m)^[ \t]*- id: ' + [regex]::Escape($presetId) + '[ \t]*\r?$'
    if ([regex]::IsMatch($text, $pattern)) {
        Write-Host "预设 $presetId 已存在，跳过追加。"
    }
    else {
        $text = $text.TrimEnd() + $nl + $nl + $fragment.TrimEnd() + $nl
        Write-Host "已追加预设 $presetId。"
    }
}

if ($text -match '(?m)^\s*selectedDefault:') {
    $text = [regex]::Replace($text, '(?m)^(\s*)selectedDefault:.*$', '$1selectedDefault: TIGER_HU')
    Write-Host 'agent-preset-registry.selectedDefault 已指向 TIGER_HU。'
}
elseif ($text -match '(?m)^\s*- id: agent-preset-registry') {
    $extra = @(
        '',
        '- id: agent-preset-registry',
        "  name: '@deepseek-ai/dsh-agent-preset-registry'",
        '  config:',
        '    selectedDefault: TIGER_HU'
    ) -join $nl
    $text = $text.TrimEnd() + $nl + $extra + $nl
    Write-Host '已为 agent-preset-registry 补充 selectedDefault。'
}
else {
    $extra = @(
        '',
        '- id: agent-preset-registry',
        "  name: '@deepseek-ai/dsh-agent-preset-registry'",
        '  config:',
        '    default: standard',
        '    selectedDefault: TIGER_HU'
    ) -join $nl
    $text = $text.TrimEnd() + $nl + $extra + $nl
    Write-Host '已注册 agent-preset-registry 并选中 TIGER_HU。'
}

# 本地千问模式依赖更长的 run_code 超时；补丁层没有 ptc-runtime 时才补。
if ($text -match '(?m)^- id: ptc-runtime[ \t]*\r?$') {
    Write-Host 'ptc-runtime 已有配置，跳过超时设置（当前值以补丁层为准）。'
}
else {
    $extra = @(
        '',
        '- id: ptc-runtime',
        '  config:',
        '    timeoutMs: 900000',
        '    maxTimeoutMs: 900000'
    ) -join $nl
    $text = $text.TrimEnd() + $nl + $extra + $nl
    Write-Host '已放宽 ptc-runtime 的 run_code 超时到 15 分钟。'
}

[System.IO.File]::WriteAllText($patchPath, $text, $utf8)

Write-Host ''
Write-Host "完成：$patchPath"
Write-Host '重启 DSH 后，新建会话可在预设列表里选择 TIGER_HU 或 TIGER_HU_LQW。'
