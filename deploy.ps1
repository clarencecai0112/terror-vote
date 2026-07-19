# Deploy poll site to GitHub Pages
# Run in PowerShell: .\deploy.ps1

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

$Git = Join-Path $Root ".tools\mingit\cmd\git.exe"
if (-not (Test-Path $Git)) {
    $Git = "git"
}

$env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")

gh auth status *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "需要登录 GitHub（会打开浏览器）..."
    gh auth login -h github.com -p https -w
    if ($LASTEXITCODE -ne 0) { throw "GitHub 登录失败，请重试 gh auth login" }
}

$RepoName = "wutong-horror-poll"
$User = gh api user -q .login
$PagesUrl = "https://$User.github.io/$RepoName/"

if (-not (Test-Path ".git")) {
    & $Git init
    & $Git branch -M main
}

gh repo view "$User/$RepoName" *> $null
$repoExists = ($LASTEXITCODE -eq 0)

if (-not $repoExists) {
    gh repo create $RepoName --public --source=. --remote=origin --description "深圳梧桐山恐怖投票"
} else {
    $remotes = & $Git remote 2>$null
    if ($remotes -notcontains "origin") {
        & $Git remote add origin "https://github.com/$User/$RepoName.git"
    }
}

& $Git add index.html images .nojekyll .gitignore deploy.ps1
& $Git status --short
$pending = & $Git diff --cached --name-only
if ($pending) {
    & $Git -c user.name="$User" -c user.email="$User@users.noreply.github.com" commit -m "Deploy horror poll to GitHub Pages"
}

& $Git push -u origin main

gh api -X PUT "repos/$User/$RepoName/pages" -f build_type=legacy -f "source[branch]=main" -f "source[path]=/"
gh api "repos/$User/$RepoName/pages" -q .html_url

Write-Host ""
Write-Host "部署完成！固定链接："
Write-Host $PagesUrl
Write-Host ""
Write-Host "若刚开启 Pages，可能需要等 1-2 分钟生效。"
