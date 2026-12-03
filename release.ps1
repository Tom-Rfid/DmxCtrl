<#
.SYNOPSIS
  Publie une version de DmxController (installateur + zip portable).

.DESCRIPTION
  Deux façons de faire (voir docs/RELEASE.md) :

  1. Par GitHub (par défaut, recommandé)
       .\release.ps1 2.0.1
     Vérifie le dépôt, crée le tag v2.0.1 et le pousse. Le workflow
     .github/workflows/release.yml compile sur un serveur Windows de GitHub et
     publie la release avec les deux fichiers.

  2. À la main, sur ce PC
       .\release.ps1 2.0.1 -Local            fabrique les fichiers dans dist\
       .\release.ps1 2.0.1 -Local -Upload    ... et les publie sur GitHub (gh CLI)
     Il faut le SDK .NET 10 ; l'installateur demande Inno Setup 6
     (winget install JRSoftware.InnoSetup), sinon seul le zip est fabriqué.

.PARAMETER Version
  Numéro de version, ex. 2.0.1 (le "v" devant est accepté).
.PARAMETER Local
  Compile sur ce PC au lieu de passer par le workflow GitHub.
.PARAMETER Upload
  Avec -Local : crée la release GitHub et y joint les fichiers (gh CLI connecté).
.PARAMETER SkipTests
  Avec -Local : ne lance pas les tests.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$Version,
    [switch]$Local,
    [switch]$Upload,
    [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot

$Repo = 'Tom-Rfid/DmxCtrl'

function Fail([string]$Message) {
    Write-Host "ERREUR : $Message" -ForegroundColor Red
    exit 1
}

function Step([string]$Message) {
    Write-Host ''
    Write-Host "== $Message" -ForegroundColor Cyan
}

# Runs a native command and stops on a non-zero exit code.
function Run([string]$Exe, [string[]]$Arguments) {
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { Fail "$Exe $($Arguments -join ' ') a échoué (code $LASTEXITCODE)" }
}

function Has([string]$Command) {
    return [bool](Get-Command $Command -ErrorAction SilentlyContinue)
}

# --- Version -----------------------------------------------------------------------
$Version = $Version.Trim().TrimStart('v', 'V')
if ($Version -notmatch '^\d+\.\d+\.\d+$') { Fail "version invalide '$Version' (attendu : 2.0.1)" }
$Tag = "v$Version"
if ($Upload -and -not $Local) { Fail '-Upload ne sert qu''avec -Local' }

# --- 1. Par GitHub : tag + push, le workflow fait le reste -------------------------
if (-not $Local) {
    if (-not (Has 'git')) { Fail 'git introuvable' }

    Step 'Vérification du dépôt'
    $branch = (git rev-parse --abbrev-ref HEAD).Trim()
    if ($branch -ne 'main') { Fail "tu es sur la branche '$branch' : passe sur main (git checkout main)" }
    if (git status --porcelain) { Fail 'des fichiers sont modifiés ou non suivis : commit ou annule-les d''abord' }

    Run 'git' @('fetch', '--quiet', '--tags', 'origin', 'main')
    $headLocal = (git rev-parse HEAD).Trim()
    $headRemote = (git rev-parse origin/main).Trim()
    if ($headLocal -ne $headRemote) {
        Fail 'main n''est pas à jour avec GitHub : fais git pull (ou git push si tu as des commits à envoyer)'
    }
    if (git tag --list $Tag) { Fail "le tag $Tag existe déjà : choisis un autre numéro" }

    Step "Création et envoi du tag $Tag"
    Run 'git' @('tag', '-a', $Tag, '-m', "DmxController $Version")
    Run 'git' @('push', 'origin', $Tag)

    Write-Host ''
    Write-Host "OK : le workflow Release est lancé pour $Tag (environ 5 minutes)." -ForegroundColor Green
    Write-Host "  Suivi   : https://github.com/$Repo/actions"
    Write-Host "  Release : https://github.com/$Repo/releases/tag/$Tag"
    if (Has 'gh') { Write-Host '  Ou dans ce terminal : gh run watch' }
    exit 0
}

# --- 2. À la main, sur ce PC --------------------------------------------------------
if (-not (Has 'dotnet')) { Fail 'dotnet introuvable : installe le SDK .NET 10 (https://dotnet.microsoft.com/download)' }

$Publish = Join-Path $PSScriptRoot 'publish\win-x64'
$Dist = Join-Path $PSScriptRoot 'dist'
$Zip = Join-Path $Dist "DmxController-$Version-win-x64-portable.zip"
$Setup = Join-Path $Dist "DmxController-$Version-setup.exe"

if (-not $SkipTests) {
    Step 'Tests'
    Run 'dotnet' @('test', 'Tests/DmxController.Tests.csproj', '-c', 'Release')
}

Step "Compilation de l'exe portable ($Version)"
if (Test-Path $Publish) { Remove-Item $Publish -Recurse -Force }
Run 'dotnet' @('publish', 'App/DmxController.csproj', '-c', 'Release', '-r', 'win-x64', '--self-contained', 'true',
    '-p:PublishSingleFile=true', '-p:IncludeNativeLibrariesForSelfExtract=true',
    '-p:EnableCompressionInSingleFile=true', '-p:DebugType=none', "-p:Version=$Version", '-o', $Publish)

Step 'Zip portable'
New-Item -ItemType Directory -Force (Join-Path $Publish 'Examples') | Out-Null
Copy-Item 'examples/*.json' (Join-Path $Publish 'Examples')
Copy-Item 'examples/README.txt' (Join-Path $Publish 'README.txt')
Copy-Item 'LICENSE' (Join-Path $Publish 'LICENSE.txt')
New-Item -ItemType Directory -Force $Dist | Out-Null
if (Test-Path $Zip) { Remove-Item $Zip -Force }
Compress-Archive -Path (Join-Path $Publish '*') -DestinationPath $Zip

Step 'Installateur (Inno Setup)'
$iscc = $null
$candidates = @()
if (${env:ProgramFiles(x86)}) { $candidates += Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe' }
if ($env:ProgramFiles) { $candidates += Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe' }
if ($env:LOCALAPPDATA) { $candidates += Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe' }
foreach ($c in $candidates) { if (Test-Path $c) { $iscc = $c; break } }
if (-not $iscc -and (Has 'ISCC.exe')) { $iscc = (Get-Command 'ISCC.exe').Source }

$files = @($Zip)
if ($iscc) {
    Run $iscc @("/DAppVersion=$Version", 'installer/DmxController.iss')
    $files = @($Setup, $Zip)
} else {
    Write-Host 'Inno Setup 6 introuvable : installateur non fabriqué (seul le zip est prêt).' -ForegroundColor Yellow
    Write-Host '  Pour l''installer : winget install JRSoftware.InnoSetup'
    if ($Upload) { Fail 'pas d''envoi sur GitHub sans installateur : installe Inno Setup puis relance' }
}

Write-Host ''
Write-Host 'Fichiers prêts :' -ForegroundColor Green
foreach ($f in $files) { Write-Host "  $f  ($([math]::Round((Get-Item $f).Length / 1MB, 1)) Mo)" }

if (-not $Upload) {
    Write-Host ''
    Write-Host "Pour les publier : .\release.ps1 $Version -Local -Upload  (ou le workflow GitHub, voir docs/RELEASE.md)"
    exit 0
}

# --- Envoi sur GitHub (gh CLI) -------------------------------------------------------
Step "Publication de la release $Tag"
if (-not (Has 'gh')) { Fail 'gh introuvable : winget install GitHub.cli, puis gh auth login' }
& gh auth status *> $null
if ($LASTEXITCODE -ne 0) { Fail 'gh n''est pas connecté : lance gh auth login' }

$notes = Join-Path $Dist 'release-notes.md'
(Get-Content '.github/release-notes.md' -Raw -Encoding UTF8).Replace('{VERSION}', $Version) |
    Set-Content $notes -Encoding UTF8

& gh release view $Tag --repo $Repo *> $null
if ($LASTEXITCODE -eq 0) {
    Write-Host "La release $Tag existe déjà : les fichiers sont remplacés."
    Run 'gh' (@('release', 'upload', $Tag) + $files + @('--clobber', '--repo', $Repo))
} else {
    $commit = (git rev-parse HEAD).Trim()
    Run 'gh' (@('release', 'create', $Tag) + $files +
        @('--repo', $Repo, '--target', $commit, '--title', "DmxController $Version", '--notes-file', $notes))
}

Write-Host ''
Write-Host "OK : https://github.com/$Repo/releases/tag/$Tag" -ForegroundColor Green
