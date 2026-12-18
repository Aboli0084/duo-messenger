# DUO Full Monorepo Verification Script (Windows PowerShell)
$ErrorActionPreference = "Stop"

Write-Host "=== 1. Cloudflare Workers Typecheck & Unit/Integration Tests ===" -ForegroundColor Cyan
Push-Location "$PSScriptRoot\..\backend\cloudflare"
npm.cmd run typecheck
npm.cmd test
Pop-Location

Write-Host "=== 2. Next.js Admin Dashboard Typecheck & Production Build ===" -ForegroundColor Cyan
Push-Location "$PSScriptRoot\..\apps\admin"
npm.cmd run typecheck
npm.cmd run build
Pop-Location

Write-Host "=== 3. Dart / Flutter Packages (when Flutter SDK is installed) ===" -ForegroundColor Cyan
if (Get-Command flutter -ErrorAction SilentlyContinue) {
    Push-Location "$PSScriptRoot\..\packages\crypto_core"
    dart pub get
    dart test
    Pop-Location
    Push-Location "$PSScriptRoot\..\apps\mobile"
    flutter pub get
    flutter analyze
    Pop-Location
    Push-Location "$PSScriptRoot\..\apps\desktop"
    flutter pub get
    flutter analyze
    Pop-Location
} else {
    Write-Host "Flutter/Dart SDK not found on PATH. Install Flutter 3.24+ to run Dart/Flutter checks." -ForegroundColor Yellow
}

Write-Host "=== Verification Complete ===" -ForegroundColor Green
