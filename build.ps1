#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Build script for Bedoy Writes Hugo blog

.DESCRIPTION
    PowerShell build script with more features than batch file

.PARAMETER Action
    Action to perform: serve, build, clean, new, deploy

.PARAMETER Section
    Section for new post: buku, cerpen, prosa, about

.PARAMETER Title
    Title for new post

.EXAMPLE
    .\build.ps1 serve
    .\build.ps1 build
    .\build.ps1 new buku "Judul Buku Baru"
    .\build.ps1 deploy
#>

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet('serve', 'build', 'clean', 'new', 'deploy')]
    [string]$Action = 'build',

    [Parameter(Mandatory=$false)]
    [ValidateSet('buku', 'cerpen', 'prosa', 'about')]
    [string]$Section = 'cerpen',

    [Parameter(Mandatory=$false)]
    [string]$Title = 'Judul Baru'
)

$HugoExe = "C:/Users/USER/AppData/Local/Microsoft/WinGet/Packages/Hugo.Hugo_Microsoft.Winget.Source_8wekyb3d8bbwe/hugo.exe"
$Config = 'hugo.toml'
$BaseDir = $PSScriptRoot

function Test-Hugo {
    try {
        $version = & $HugoExe version
        Write-Host "[OK] Hugo found: $version" -ForegroundColor Green
        return $true
    } catch {
        Write-Error "Hugo not found. Install: winget install Hugo.Hugo"
        return $false
    }
}

function Invoke-Serve {
    Write-Host "[INFO] Starting Hugo dev server at http://localhost:1313 ..." -ForegroundColor Cyan
    & $HugoExe server --config $Config --buildDrafts --buildFuture -D --bind 0.0.0.0 --port 1313
}

function Invoke-Build {
    Write-Host "[INFO] Building production site..." -ForegroundColor Cyan
    & $HugoExe --config $Config --minify --gc
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[OK] Build complete! Output in ./public/" -ForegroundColor Green
        Write-Host "[INFO] Deploy: Push ./public/ to gh-pages branch or use Netlify/Vercel" -ForegroundColor Yellow
    } else {
        Write-Error "Build failed"
        exit 1
    }
}

function Invoke-Clean {
    Write-Host "[INFO] Cleaning build artifacts..." -ForegroundColor Cyan
    @('public', 'resources') | ForEach-Object {
        $path = Join-Path $BaseDir $_
        if (Test-Path $path) {
            Remove-Item $path -Recurse -Force
            Write-Host "  Removed: $_"
        }
    }
    Write-Host "[OK] Clean complete" -ForegroundColor Green
}

function Invoke-New {
    $slug = $Title -replace '[^a-zA-Z0-9\s-]', '' -replace '\s+', '-' -replace '-+', '-' -replace '^-|-$', ''
    $filename = "$slug.md"
    $archetype = Join-Path $BaseDir "archetypes/$Section.md"
    
    Write-Host "[INFO] Creating new $Section post: $Title" -ForegroundColor Cyan
    Write-Host "   Slug: $slug" -ForegroundColor Gray
    
    $args = @("new", "$Section/$filename", "--config", $Config)
    if (Test-Path $archetype) {
        $args += "--kind", $Section
    }
    
    & $HugoExe @args
    
    $newFile = Join-Path $BaseDir "content/$Section/$filename"
    if (Test-Path $newFile) {
        Write-Host "[OK] Created: $newFile" -ForegroundColor Green
    }
}

function Invoke-Deploy {
    Write-Host "[INFO] Deploying to GitHub Pages..." -ForegroundColor Cyan
    
    # Build first
    Invoke-Build
    if ($LASTEXITCODE -ne 0) { exit 1 }
    
    # Check if public folder exists
    $publicDir = Join-Path $BaseDir 'public'
    if (-not (Test-Path $publicDir)) {
        Write-Error "Public directory not found"
        exit 1
    }
    
    # Deploy using gh-pages branch
    $repoUrl = & git config --get remote.origin.url 2>$null
    if (-not $repoUrl) {
        Write-Warning "No git remote found. Manual deploy needed."
        Write-Host "Run: cd public && git init && git add . && git commit -m 'Deploy' && git push -f <repo> main:gh-pages"
        return
    }
    
    Write-Host "[INFO] Pushing to gh-pages branch..."
    Push-Location $publicDir
    try {
        & git add . 
        $commitMsg = "Deploy: $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
        & git commit -m $commitMsg -q
        & git push -f origin HEAD:gh-pages
        Write-Host "[OK] Deployed to GitHub Pages!" -ForegroundColor Green
    } catch {
        Write-Error "Deploy failed"
    } finally {
        Pop-Location
    }
}

# Main
if (-not (Test-Hugo)) { exit 1 }

switch ($Action) {
    'serve'   { Invoke-Serve }
    'build'   { Invoke-Build }
    'clean'   { Invoke-Clean }
    'new'     { Invoke-New }
    'deploy'  { Invoke-Deploy }
    default   { Write-Host 'Usage: .\build.ps1 [serve|build|clean|new|deploy] [section] [title]' }
}
