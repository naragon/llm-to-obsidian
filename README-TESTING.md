# Testing Guide for llmo Scripts

This document provides comprehensive instructions for running and developing tests for the `llmo.sh` and `llmo.ps1` scripts.

## Overview

Both scripts have been refactored to support comprehensive unit testing:
- **Bash Script (`llmo.sh`)**: Tested with BATS (Bash Automated Testing System)
- **PowerShell Script (`llmo.ps1`)**: Tested with Pester

Each test suite contains **30+ test cases** covering:
- Argument validation
- Filename sanitization
- Timestamp generation
- Directory creation
- LLM command mocking
- File writing
- Integration tests
- Configuration handling
- Error scenarios

## Quick Start

### Bash Tests

```bash
# Run all Bash tests
./test-runner.sh

# Or run directly with bats
bats tests/bash/llmo.bats
```

### PowerShell Tests

```powershell
# Run all PowerShell tests
./test-runner.ps1

# Or run directly with Pester
Invoke-Pester -Path tests/powershell/llmo.Tests.ps1
```

## Installation

### Prerequisites for Bash Testing

#### macOS
```bash
# Install BATS
brew install bats-core

# Optional: Install helper libraries for better assertions
mkdir -p tests/bash/test_helper
cd tests/bash/test_helper
git clone https://github.com/bats-core/bats-support
git clone https://github.com/bats-core/bats-assert
git clone https://github.com/bats-core/bats-file
cd ../../..
```

#### Linux (Ubuntu/Debian)
```bash
# Install BATS
sudo apt-get update
sudo apt-get install bats

# Optional: Install helper libraries
mkdir -p tests/bash/test_helper
cd tests/bash/test_helper
git clone https://github.com/bats-core/bats-support
git clone https://github.com/bats-core/bats-assert
git clone https://github.com/bats-core/bats-file
cd ../../..
```

#### Manual Installation
```bash
git clone https://github.com/bats-core/bats-core.git
cd bats-core
sudo ./install.sh /usr/local
cd ..
rm -rf bats-core
```

### Prerequisites for PowerShell Testing

#### PowerShell 5.1+ or PowerShell Core

```powershell
# Install Pester
Install-Module -Name Pester -Force -SkipPublisherCheck

# Verify installation
Get-Module -ListAvailable Pester
```

#### Alternative: Update Existing Pester

```powershell
# Update to latest version
Update-Module -Name Pester
```

## Running Tests

### Bash Tests

#### Run All Tests
```bash
./test-runner.sh
```

#### Run Specific Test
```bash
# Filter by test name
bats tests/bash/llmo.bats --filter "sanitize_filename"

# Run with verbose output
bats tests/bash/llmo.bats --verbose

# Run with timing information
bats tests/bash/llmo.bats --timing
```

#### Run with Detailed Output
```bash
bats tests/bash/llmo.bats --verbose --trace
```

### PowerShell Tests

#### Run All Tests
```powershell
./test-runner.ps1
```

#### Run Specific Test File
```powershell
Invoke-Pester -Path tests/powershell/llmo.Tests.ps1
```

#### Run Specific Test by Name
```powershell
Invoke-Pester -Path tests/powershell/llmo.Tests.ps1 -FullName "*Should remove special characters*"
```

#### Run with Detailed Output
```powershell
$config = New-PesterConfiguration
$config.Run.Path = "tests/powershell"
$config.Output.Verbosity = "Detailed"
Invoke-Pester -Configuration $config
```

#### Run Without Code Coverage
```powershell
$config = New-PesterConfiguration
$config.Run.Path = "tests/powershell"
$config.CodeCoverage.Enabled = $false
Invoke-Pester -Configuration $config
```

## Test Structure

### Bash Test Suite (`tests/bash/llmo.bats`)

```bash
tests/bash/
├── llmo.bats              # Main test file (32 tests)
└── test_helper/           # Optional helper libraries
    ├── bats-support/
    ├── bats-assert/
    └── bats-file/
```

**Test Categories:**
- Argument validation (2 tests)
- Filename sanitization (8 tests)
- Timestamp generation (2 tests)
- Directory creation (3 tests)
- LLM command mocking (3 tests)
- File writing (3 tests)
- Integration tests (4 tests)
- Configuration (3 tests)

### PowerShell Test Suite (`tests/powershell/llmo.Tests.ps1`)

```
tests/powershell/
├── llmo.Tests.ps1         # Main test file (34 tests)
├── test-results.xml       # Generated: NUnit format results
└── coverage.xml           # Generated: JaCoCo format coverage
```

**Test Categories:**
- Argument validation (2 tests)
- Filename sanitization (9 tests)
- Timestamp generation (2 tests)
- Directory creation (3 tests)
- LLM command mocking (3 tests)
- File writing (4 tests)
- Integration tests (6 tests)
- Error handling (2 tests)
- Configuration (4 tests)

## Understanding Test Output

### Bash Test Output

```bash
✓ validate_arguments: fails with no arguments
✓ validate_arguments: succeeds with valid argument
✓ sanitize_filename: removes special characters
...
32 tests, 0 failures
```

**Success**: All tests show ✓
**Failure**: Failed tests show ✗ with error details

### PowerShell Test Output

```
Starting discovery in 1 files.
Discovery found 34 tests in 45ms.
Running tests.
[+] Test-Arguments 2/2
[+] Get-SanitizedFilename 9/9
[+] Get-FormattedTimestamp 2/2
...
Tests completed in 1.23s
Tests Passed: 34, Failed: 0, Skipped: 0
```

**Success**: All tests show [+] and "Failed: 0"
**Failure**: Failed tests show [-] with detailed error information

## Debugging Failed Tests

### Bash Debugging

#### View Full Error Output
```bash
bats tests/bash/llmo.bats --verbose
```

#### Run Single Failing Test
```bash
bats tests/bash/llmo.bats --filter "test_name"
```

#### Enable Trace Mode
```bash
bats tests/bash/llmo.bats --trace
```

#### Inspect Test Environment
Add this to a test to pause and inspect:
```bash
@test "debug test" {
    echo "TEMP_DIR: $TEST_TEMP_DIR"
    echo "VAULT_PATH: $VAULT_PATH"
    ls -la "$TEST_TEMP_DIR"
    sleep 10  # Time to inspect manually
}
```

### PowerShell Debugging

#### Run Specific Failing Test
```powershell
Invoke-Pester -Path tests/powershell/llmo.Tests.ps1 -FullName "*exact test name*"
```

#### Enable Detailed Output
```powershell
$config = New-PesterConfiguration
$config.Output.Verbosity = "Detailed"
$config.Run.Path = "tests/powershell"
Invoke-Pester -Configuration $config
```

#### Debug in VS Code
Set a breakpoint in the test file and run:
```powershell
Invoke-Pester -Path tests/powershell/llmo.Tests.ps1
```

#### Add Debug Breakpoint
```powershell
It "Should do something" {
    Wait-Debugger  # Pauses execution
    # Test code here
}
```

## Mocking External Dependencies

### Bash Mocking Strategy

The tests mock external commands by manipulating the `PATH` variable:

```bash
setup() {
    export TEST_TEMP_DIR="$(mktemp -d)"
    export PATH="$TEST_TEMP_DIR/mocks:$PATH"

    # Create mock llm command
    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "Mocked response"
exit 0
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"
}
```

**Available Mocks:**
- `llm`: Mocked LLM command
- `date`: Can be mocked as a function

### PowerShell Mocking Strategy

Pester provides built-in mocking:

```powershell
Mock llm {
    return "Mocked response"
}

Mock Get-Date {
    return [DateTime]::Parse("2025-01-15 14:30:00")
}

# Verify mock was called
Should -Invoke llm -Times 1
```

## Code Coverage

### Bash Coverage (Optional)

```bash
# Install kcov
brew install kcov  # macOS
# OR
sudo apt-get install kcov  # Linux

# Run with coverage
kcov --include-path=. coverage bats tests/bash/llmo.bats

# View report
open coverage/index.html
```

### PowerShell Coverage (Built-in)

Coverage is automatically generated when running `test-runner.ps1`:

```powershell
# View coverage in output
./test-runner.ps1

# Coverage report saved to:
# tests/powershell/coverage.xml (JaCoCo format)
```

**Coverage Goal**: Aim for 80%+ coverage

## Writing New Tests

### Bash Test Template

```bash
@test "function_name: description of test" {
    # Arrange
    local input="test input"

    # Act
    result=$(function_name "$input")

    # Assert
    [ "$result" = "expected output" ]
    [ "$status" -eq 0 ]
}
```

### PowerShell Test Template

```powershell
Describe "Function-Name" {
    It "Should do something specific" {
        # Arrange
        $input = "test input"

        # Act
        $result = Function-Name -Parameter $input

        # Assert
        $result | Should -Be "expected output"
    }
}
```

## Continuous Integration

### GitHub Actions Example

```yaml
name: Run Tests

on: [push, pull_request]

jobs:
  test-bash:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      - name: Install BATS
        run: sudo apt-get install -y bats
      - name: Run Bash tests
        run: ./test-runner.sh

  test-powershell:
    runs-on: windows-latest
    steps:
      - uses: actions/checkout@v3
      - name: Install Pester
        shell: pwsh
        run: Install-Module -Name Pester -Force -SkipPublisherCheck
      - name: Run PowerShell tests
        shell: pwsh
        run: ./test-runner.ps1
```

## Troubleshooting

### Common Issues

#### Bash: "bats: command not found"
```bash
# Install BATS first
brew install bats-core  # macOS
# OR
sudo apt-get install bats  # Linux
```

#### Bash: Helper libraries not found
The tests will run without helper libraries, but with basic assertions. To install:
```bash
mkdir -p tests/bash/test_helper
cd tests/bash/test_helper
git clone https://github.com/bats-core/bats-support
git clone https://github.com/bats-core/bats-assert
git clone https://github.com/bats-core/bats-file
```

#### PowerShell: "Module 'Pester' not found"
```powershell
Install-Module -Name Pester -Force -SkipPublisherCheck
```

#### PowerShell: Old Pester version
```powershell
# Update to latest
Update-Module -Name Pester
# OR uninstall and reinstall
Uninstall-Module -Name Pester -AllVersions
Install-Module -Name Pester -Force -SkipPublisherCheck
```

#### Tests fail due to file permissions
```bash
# Make scripts executable
chmod +x llmo.sh test-runner.sh tests/bash/llmo.bats
```

#### Mock not working in Bash tests
Ensure the mock directory is in PATH and the mock script is executable:
```bash
ls -la "$TEST_TEMP_DIR/mocks"
echo "$PATH"
```

## Best Practices

1. **Run tests before committing**: Ensure all tests pass
2. **Write tests for bug fixes**: Add test case that reproduces the bug
3. **Keep tests isolated**: Each test should be independent
4. **Use descriptive test names**: Name should describe what is being tested
5. **Mock external dependencies**: Never call real LLM APIs in tests
6. **Clean up after tests**: Tests should not leave artifacts
7. **Test edge cases**: Empty strings, very long inputs, special characters
8. **Test error conditions**: Not just happy path

## Additional Resources

- **BATS Documentation**: https://bats-core.readthedocs.io/
- **Pester Documentation**: https://pester.dev/docs/quick-start
- **BATS Assertions**: https://github.com/bats-core/bats-assert
- **Pester Assertions**: https://pester.dev/docs/assertions/

## Getting Help

If you encounter issues with the tests:

1. Check this documentation
2. Run tests with verbose output
3. Verify testing frameworks are installed correctly
4. Check that scripts have not been modified in a way that breaks the execution guard
5. Ensure mocks are set up correctly in test environment
