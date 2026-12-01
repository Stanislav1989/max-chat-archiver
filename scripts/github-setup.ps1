# Настройка GitHub-репозитория: описание, темы, релиз с подписанным .xpi
#
# Запуск (токен спрашивается интерактивно и нигде не сохраняется):
#   powershell -ExecutionPolicy Bypass -File scripts\github-setup.ps1
#
# Нужен токен GitHub. Варианты:
#   • fine-grained: доступ только к репозиторию max-chat-archiver,
#     права Contents: Read and write + Administration: Read and write;
#   • classic: scope repo.
# Срок действия ставьте минимальный (1 день) и отзывайте токен после запуска.

#Requires -Version 5.1

param(
    [string]$Owner = 'Stanislav1989',
    [string]$Repo = 'max-chat-archiver',
    [string]$Tag = 'v1.2.2',
    [string]$Asset = 'dist\max-chat-archiver-1.2.2-signed.xpi',
    [string]$TokenFile = ''
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$root = Split-Path -Parent $PSScriptRoot

if ($TokenFile) {
    $token = (Get-Content -LiteralPath (Join-Path $root $TokenFile) -Raw).Trim()
}
else {
    $secure = Read-Host -AsSecureString 'Вставьте GitHub token (ввод скрыт)'
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try { $token = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}
if (-not $token) { throw 'Токен не введён.' }

$headers = @{
    Authorization          = "Bearer $token"
    Accept                 = 'application/vnd.github+json'
    'X-GitHub-Api-Version' = '2022-11-28'
    'User-Agent'           = 'max-chat-archiver-setup'
}

function Invoke-GitHub {
    param(
        [string]$Method,
        [string]$Uri,
        [object]$Payload
    )
    $params = @{
        Method  = $Method
        Uri     = $Uri
        Headers = $headers
    }
    if ($null -ne $Payload) {
        $json = $Payload | ConvertTo-Json -Depth 6
        $params.Body = [Text.Encoding]::UTF8.GetBytes($json)
        $params.ContentType = 'application/json; charset=utf-8'
    }
    Invoke-RestMethod @params
}

# --- 1. описание, домашняя ссылка, темы -------------------------------------
Write-Host 'Обновляю описание, ссылку и темы...' -ForegroundColor Cyan
try {
    $repoInfo = Invoke-GitHub -Method Patch -Uri "https://api.github.com/repos/$Owner/$Repo" -Payload @{
        description = 'Firefox extension: exports a MAX (web.max.ru) chat with all messages, photos and files into a single offline HTML archive. Free, no limits on chat size.'
        homepage    = 'https://addons.mozilla.org/ru/firefox/addon/архивация-чатов-в-max/'
        topics      = @('firefox-extension', 'webextension', 'max', 'messenger', 'archive', 'export', 'offline-first')
    }
    Write-Host ('  description: ' + $repoInfo.description)
    Write-Host ('  homepage   : ' + $repoInfo.homepage)
    Write-Host ('  topics     : ' + ($repoInfo.topics -join ', '))
}
catch {
    Write-Warning 'Не удалось изменить описание, ссылку и темы репозитория.'
    Write-Host  '  Причина: у токена нет права Administration (Read and write) для этого репозитория.' -ForegroundColor Yellow
    Write-Host  '  Это не мешает создать релиз — продолжаю. Темы и описание можно вписать вручную в About.' -ForegroundColor Yellow
}

# --- 2. релиз ----------------------------------------------------------------
$notesPath = Join-Path $root 'store\release-notes-1.2.2.md'
$notes = if (Test-Path $notesPath) { Get-Content $notesPath -Raw -Encoding UTF8 } else { 'Первый публичный релиз.' }

$release = $null
try {
    try {
        $release = Invoke-GitHub -Method Get -Uri "https://api.github.com/repos/$Owner/$Repo/releases/tags/$Tag"
        Write-Host "Релиз $Tag уже существует." -ForegroundColor Yellow
    }
    catch {
        Write-Host "Создаю релиз $Tag..." -ForegroundColor Cyan
        $release = Invoke-GitHub -Method Post -Uri "https://api.github.com/repos/$Owner/$Repo/releases" -Payload @{
            tag_name   = $Tag
            name       = '1.2.2'
            body       = $notes
            draft      = $false
            prerelease = $false
        }
    }
}
catch {
    Write-Warning 'Не удалось создать релиз.'
    Write-Host '  Нужно право Contents: Read and write (fine-grained) или scope repo (classic).' -ForegroundColor Yellow
    Write-Host ('  Ответ GitHub: ' + $_.Exception.Message) -ForegroundColor DarkGray
    return
}
Write-Host ('  релиз: ' + $release.html_url)

# --- 3. вложение -------------------------------------------------------------
$assetPath = Resolve-Path (Join-Path $root $Asset) -ErrorAction SilentlyContinue
if (-not $assetPath) {
    Write-Warning "Не найден файл $Asset — вложение пропущено. Скачайте подписанный .xpi с addons.mozilla.org."
    return
}
$assetName = [IO.Path]::GetFileName($assetPath)

$existing = Invoke-GitHub -Method Get -Uri "https://api.github.com/repos/$Owner/$Repo/releases/$($release.id)/assets"
if ($existing | Where-Object { $_.name -eq $assetName }) {
    Write-Host "Файл $assetName уже приложен." -ForegroundColor Yellow
}
else {
    Write-Host "Загружаю $assetName ($([math]::Round((Get-Item $assetPath).Length / 1KB, 1)) КБ)..." -ForegroundColor Cyan
    $uploaded = Invoke-RestMethod -Method Post `
        -Uri "https://uploads.github.com/repos/$Owner/$Repo/releases/$($release.id)/assets?name=$([uri]::EscapeDataString($assetName))" `
        -Headers $headers -ContentType 'application/octet-stream' -InFile $assetPath
    Write-Host ('  загружено: ' + $uploaded.browser_download_url)
}

Write-Host 'Готово.' -ForegroundColor Green
