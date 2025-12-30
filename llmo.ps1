# --- CONFIGURATION ---
# Replace this with the ACTUAL path to your Obsidian vault
$VaultPath = "$Home\Documents\MyVault"
$Subfolder = "llm"
$SaveDir = Join-Path $VaultPath $Subfolder

$Model = "gpt-5-nano"

# Ensure the directory exists
if (!(Test-Path -Path $SaveDir)) {
    New-Item -ItemType Directory -Path $SaveDir | Out-Null
}

if ($args.Count -eq 0) {
    Write-Host "Usage: .\llmo.ps1 'Your prompt here'" -ForegroundColor Red
    exit
}

$SystemPrompt = "Write your output in Markdown"
$Query = $args[0]
# Format title for Obsidian (remove illegal filename characters)
$SafeTitle = [regex]::Replace($Query, '[^\w\s]', '')
if ($SafeTitle.Length -gt 40) { $SafeTitle = $SafeTitle.Substring(0, 40).Trim() }

$Timestamp = Get-Date -Format "yyyy-MM-dd_HHmm"
$FileName = "$Timestamp $SafeTitle.md"
$FilePath = Join-Path $SaveDir $FileName

Write-Host "Querying $Model..." -ForegroundColor Cyan
$Response = llm -m $Model $Query -s $SystemPrompt

Write-Host $Response
# Create Markdown Content with YAML Frontmatter
$MarkdownContent = @"
---
date: $(Get-Date -Format "yyyy-MM-dd HH:mm")
model: $Model
tags: [llm-log, copilot]
---
# Query
$Query

---
# Response
$Response
"@

$MarkdownContent | Out-File -FilePath $FilePath -Encoding utf8
Write-Host "Saved to Obsidian: [[$FileName]]" -ForegroundColor Green
