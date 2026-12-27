$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$repo   = 'juls0192837465-star/antigravity-team'
$branch = 'main'
$dest   = Join-Path $env:USERPROFILE '.gemini\config\plugins\antigravity-team'
$tmp    = Join-Path $env:TEMP ('agteam_' + [guid]::NewGuid().ToString('N'))
$zip    = Join-Path $tmp 'plugin.zip'

Write-Host ""
Write-Host "  Installation du plugin Equipe Antigravity" -ForegroundColor Cyan
Write-Host "  -----------------------------------------" -ForegroundColor DarkGray

New-Item -ItemType Directory -Force -Path $tmp  | Out-Null
New-Item -ItemType Directory -Force -Path $dest | Out-Null

$url = "https://github.com/$repo/archive/refs/heads/$branch.zip"
Write-Host "  Telechargement..." -ForegroundColor Gray
Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing

Write-Host "  Extraction..." -ForegroundColor Gray
Expand-Archive -Path $zip -DestinationPath $tmp -Force

$src = Get-ChildItem -Path $tmp -Directory | Where-Object { $_.Name -like 'antigravity-team-*' } | Select-Object -First 1
if (-not $src) { throw "Telechargement impossible. Verifie ta connexion internet." }

Copy-Item -Path (Join-Path $src.FullName '*') -Destination $dest -Recurse -Force
Remove-Item -Path $tmp -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "  Plugin installe !" -ForegroundColor Green
Write-Host "  Dossier : $dest" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  Maintenant :" -ForegroundColor Green
Write-Host "   1. Ferme et rouvre Antigravity" -ForegroundColor Yellow
Write-Host "   2. Dans le chat, ecris : installe le projet de l'equipe" -ForegroundColor Yellow
Write-Host ""
