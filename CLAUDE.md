# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a simple CLI utility that queries LLM models and saves the responses as Markdown files in an Obsidian vault. The project consists of two parallel implementations:

- **llmo.sh**: Bash script for Unix/Linux/macOS
- **llmo.ps1**: PowerShell script for Windows

Both scripts provide identical functionality with platform-specific implementations.

## Architecture

The scripts follow this workflow:
1. Accept a query prompt as a command-line argument
2. Use the `llm` CLI tool (Simon Willison's llm) to query the configured model
3. Generate a timestamped, sanitized filename based on the query
4. Save the response as a Markdown file with YAML frontmatter in the Obsidian vault
5. Output an Obsidian-style wikilink to the saved file

### Key Configuration Variables

Both scripts require configuration at the top of the file:

**Bash (llmo.sh:5-6)**
- `VAULT_PATH`: Path to the Obsidian vault (default: `$HOME/Documents/Default`)
- `SUBFOLDER`: Subdirectory within vault for saved responses (default: `llm`)

**PowerShell (llmo.ps1:3-4)**
- `$VaultPath`: Path to the Obsidian vault (default: `$Home\Documents\MyVault`)
- `$Subfolder`: Subdirectory within vault for saved responses (default: `llm`)

**Both**
- `MODEL`: LLM model identifier (default: `gpt-5-nano`)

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

## Modifying the Scripts

When editing these scripts:
- Keep both implementations functionally equivalent
- The scripts are standalone and don't interact with each other
- Update configuration paths to match user's Obsidian vault location
- Model names should match those available in the user's llm installation
