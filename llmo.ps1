# --- CONFIGURATION ---
# Can be overridden when dot-sourcing for testing
param(
    [string]$VaultPath = "$Home\Documents\MyVault",
    [string]$Subfolder = "llm",
    [string]$Model = "gpt-5-nano",
    [string]$SystemPrompt = "Write your output in Markdown"
)

# --- FUNCTIONS ---

function Test-Arguments {
    param([string[]]$Arguments)

    if ($Arguments.Count -eq 0) {
        Write-Error "Usage: .\llmo.ps1 'Your prompt here'"
        return $false
    }
    return $true
}

function Get-SanitizedFilename {
    param(
        [string]$Query,
        [int]$MaxLength = 40
    )

    $sanitized = [regex]::Replace($Query, '[^\w\s]', '')
    if ($sanitized.Length -gt $MaxLength) {
        $sanitized = $sanitized.Substring(0, $MaxLength).Trim()
    }
    return $sanitized
}

function Get-FormattedTimestamp {
    param([string]$Format = "yyyy-MM-dd_HHmm")
    return Get-Date -Format $Format
}

function Invoke-LLMQuery {
    param(
        [string]$Model,
        [string]$Query,
        [string]$SystemPrompt
    )

    return & llm -m $Model $Query -s $SystemPrompt
}

function Ensure-DirectoryExists {
    param([string]$Path)

    if (!(Test-Path -Path $Path)) {
        New-Item -ItemType Directory -Path $Path | Out-Null
    }
}

function Write-MarkdownFile {
    param(
        [string]$FilePath,
        [string]$Query,
        [string]$Response,
        [string]$Model,
        [string]$Timestamp
    )

    $content = @"
---
date: $Timestamp
model: $Model
tags: [llm-log, copilot]
---
# Query
$Query

---
# Response
$Response
"@

    $content | Out-File -FilePath $FilePath -Encoding utf8
}

function Invoke-LLMOMain {
    param([string[]]$Arguments)

    try {
        # Validate arguments
        if (!(Test-Arguments -Arguments $Arguments)) {
            return $false
        }

        $query = $Arguments[0]
        $saveDir = Join-Path $script:VaultPath $script:Subfolder

        # Ensure directory exists
        Ensure-DirectoryExists -Path $saveDir

        # Generate filename
        $safeTitle = Get-SanitizedFilename -Query $query
        $timestamp = Get-FormattedTimestamp
        $fileName = "$timestamp $safeTitle.md"
        $filePath = Join-Path $saveDir $fileName

        # Query LLM
        Write-Host "Querying $script:Model..." -ForegroundColor Cyan
        $response = Invoke-LLMQuery -Model $script:Model -Query $query -SystemPrompt $script:SystemPrompt

        Write-Host $response

        # Write to file
        $formattedTimestamp = Get-Date -Format "yyyy-MM-dd HH:mm"
        Write-MarkdownFile -FilePath $filePath -Query $query -Response $response `
            -Model $script:Model -Timestamp $formattedTimestamp

        Write-Host "Saved to Obsidian: [[$fileName]]" -ForegroundColor Green
        return $true
    }
    catch {
        Write-Error "Failed to execute: $_"
        return $false
    }
}

# --- MAIN EXECUTION ---
# Only run if script is executed directly (not dot-sourced for testing)
if ($MyInvocation.InvocationName -ne '.') {
    $result = Invoke-LLMOMain -Arguments $args
    exit ([int]!$result)
}
