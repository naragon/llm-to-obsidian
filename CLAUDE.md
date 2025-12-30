# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a simple CLI utility that queries LLM models and saves the responses as Markdown files in an Obsidian vault. The project consists of two parallel implementations:

- **llmo.sh**: Bash script for Unix/Linux/macOS
- **llmo.ps1**: PowerShell script for Windows

Both scripts provide identical functionality with platform-specific implementations.

## Architecture

Both scripts have been refactored into modular, testable functions:

**Bash Functions (llmo.sh)**:
- `validate_arguments()` - Check command-line arguments
- `sanitize_filename()` - Clean query string for safe filename
- `generate_timestamp()` - Create timestamp for filename
- `generate_frontmatter_timestamp()` - Create formatted timestamp for YAML
- `call_llm()` - Execute LLM command
- `ensure_directory()` - Create vault directory if needed
- `write_markdown_file()` - Write output file with frontmatter
- `main()` - Orchestrate the workflow

**PowerShell Functions (llmo.ps1)**:
- `Test-Arguments` - Check command-line arguments
- `Get-SanitizedFilename` - Clean query string for safe filename
- `Get-FormattedTimestamp` - Create timestamp
- `Invoke-LLMQuery` - Execute LLM command
- `Ensure-DirectoryExists` - Create vault directory if needed
- `Write-MarkdownFile` - Write output file with frontmatter
- `Invoke-LLMOMain` - Orchestrate the workflow

**Execution Flow**:
1. Accept a query prompt as a command-line argument
2. Validate arguments
3. Sanitize query string to create safe filename
4. Ensure output directory exists
5. Use the `llm` CLI tool to query the configured model
6. Generate a timestamped filename
7. Save the response as a Markdown file with YAML frontmatter
8. Output an Obsidian-style wikilink to the saved file

**Execution Guards**: Both scripts include guards to prevent automatic execution when sourced for testing:
- Bash: `if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then`
- PowerShell: `if ($MyInvocation.InvocationName -ne '.') {`

### Key Configuration Variables

Both scripts require configuration at the top of the file:

**Bash (llmo.sh:5-8)** - Environment variables:
- `VAULT_PATH`: Path to the Obsidian vault (default: `$HOME/Documents/Default`)
- `SUBFOLDER`: Subdirectory within vault for saved responses (default: `llm`)
- `MODEL`: LLM model identifier (default: `gpt-5-nano`)
- `SYSTEM_PROMPT`: System prompt for LLM (default: `Write your output in Markdown`)

**PowerShell (llmo.ps1:3-7)** - Script parameters:
- `$VaultPath`: Path to the Obsidian vault (default: `$Home\Documents\MyVault`)
- `$Subfolder`: Subdirectory within vault for saved responses (default: `llm`)
- `$Model`: LLM model identifier (default: `gpt-5-nano`)
- `$SystemPrompt`: System prompt for LLM (default: `Write your output in Markdown`)

**Configuration can be overridden**:
- Bash: Via environment variables before execution
- PowerShell: Via parameters when calling or dot-sourcing

### Output Format

Generated Markdown files include:
- YAML frontmatter with `date`, `model`, and `tags` metadata
- Original query under "# Query" heading
- LLM response under "# Response" heading
- Filename format: `YYYY-MM-DD_HHMM [first 40 chars of query].md`

## Usage

```bash
# Bash
./llmo.sh "Your prompt here"

# PowerShell
.\llmo.ps1 "Your prompt here"
```

## Dependencies

- **llm CLI tool**: Must be installed and configured with appropriate API keys
  - Install: `pip install llm` or `brew install llm`
  - Configuration: Follow llm documentation for model setup

## Testing

Both scripts have comprehensive unit test suites with 30+ test cases each.

### Running Tests

```bash
# Run Bash tests
./test-runner.sh

# Run PowerShell tests
./test-runner.ps1

# Run specific Bash test
bats tests/bash/llmo.bats --filter "sanitize_filename"

# Run specific PowerShell test
Invoke-Pester -Path tests/powershell/llmo.Tests.ps1 -FullName "*Should remove special characters*"
```

### Test Prerequisites

**Bash Testing**:
- BATS (Bash Automated Testing System): `brew install bats-core`
- Optional helper libraries: bats-support, bats-assert, bats-file

**PowerShell Testing**:
- Pester: `Install-Module -Name Pester -Force -SkipPublisherCheck`

### Test Coverage

- **Argument validation**: No args, empty args, valid args
- **Filename sanitization**: Special chars, path traversal, length limits, whitespace, edge cases
- **Timestamp generation**: Format validation
- **Directory creation**: Non-existent, existing, nested paths
- **LLM mocking**: Success, failure, command not found
- **File writing**: YAML frontmatter, markdown structure, special characters, UTF-8
- **Integration**: End-to-end workflow, error handling, configuration
- **Error scenarios**: LLM failures, permission errors, invalid inputs

See `README-TESTING.md` for detailed testing documentation.

## Modifying the Scripts

When editing these scripts:
- Keep both implementations functionally equivalent
- Maintain the function-based architecture for testability
- Don't remove the execution guards (prevents auto-execution when sourced)
- Run tests after changes: `./test-runner.sh` and `./test-runner.ps1`
- Add test cases for new functionality
- Update configuration paths to match user's Obsidian vault location
- Model names should match those available in the user's llm installation

## Rollback Options

If you need to restore original scripts before refactoring:
- **Git**: `git checkout <commit-hash> llmo.sh llmo.ps1`
- **Backup files**: `cp llmo.sh.backup llmo.sh && cp llmo.ps1.backup llmo.ps1`
