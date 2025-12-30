#!/usr/bin/env pwsh

Write-Host "===================================" -ForegroundColor Cyan
Write-Host "Running Pester tests for llmo.ps1" -ForegroundColor Cyan
Write-Host "===================================" -ForegroundColor Cyan
Write-Host ""

# Check if Pester is installed
$pesterModule = Get-Module -ListAvailable -Name Pester

if (-not $pesterModule) {
    Write-Host "❌ Error: Pester is not installed" -ForegroundColor Red
    Write-Host ""
    Write-Host "Install with:" -ForegroundColor Yellow
    Write-Host "  Install-Module -Name Pester -Force -SkipPublisherCheck" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Or for PowerShell Core:" -ForegroundColor Yellow
    Write-Host "  pwsh -Command 'Install-Module -Name Pester -Force'" -ForegroundColor Yellow
    exit 1
}

Write-Host "✓ Pester found: v$($pesterModule.Version)" -ForegroundColor Green
Write-Host ""

# Import Pester
Import-Module Pester

# Configure Pester
$config = New-PesterConfiguration

$config.Run.Path = "tests/powershell"
$config.Output.Verbosity = "Detailed"
$config.Should.ErrorAction = "Continue"

# Enable test results output
$config.TestResult.Enabled = $true
$config.TestResult.OutputPath = "tests/powershell/test-results.xml"
$config.TestResult.OutputFormat = "NUnitXml"

# Enable code coverage (optional)
$config.CodeCoverage.Enabled = $true
$config.CodeCoverage.Path = "llmo.ps1"
$config.CodeCoverage.OutputPath = "tests/powershell/coverage.xml"
$config.CodeCoverage.OutputFormat = "JaCoCo"

Write-Host "Running tests..." -ForegroundColor Cyan
Write-Host ""

# Run tests
$result = Invoke-Pester -Configuration $config

Write-Host ""
Write-Host "===================================" -ForegroundColor Cyan
Write-Host "Test Results:" -ForegroundColor Cyan
Write-Host "  Total:    $($result.TotalCount)" -ForegroundColor White
Write-Host "  Passed:   $($result.PassedCount)" -ForegroundColor Green
Write-Host "  Failed:   $($result.FailedCount)" -ForegroundColor $(if ($result.FailedCount -gt 0) { "Red" } else { "Green" })
Write-Host "  Skipped:  $($result.SkippedCount)" -ForegroundColor Yellow

if ($config.CodeCoverage.Enabled -and $result.CodeCoverage) {
    $coverage = [math]::Round(($result.CodeCoverage.CoveredPercent), 2)
    Write-Host "  Coverage: $coverage%" -ForegroundColor $(if ($coverage -ge 80) { "Green" } elseif ($coverage -ge 60) { "Yellow" } else { "Red" })
}

Write-Host "===================================" -ForegroundColor Cyan
Write-Host ""

if ($result.FailedCount -gt 0) {
    Write-Host "❌ Some tests failed" -ForegroundColor Red
    exit 1
} else {
    Write-Host "✅ All tests passed!" -ForegroundColor Green
    exit 0
}
