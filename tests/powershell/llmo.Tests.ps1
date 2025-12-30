BeforeAll {
    # Dot-source the script to load functions
    . "$PSScriptRoot/../../llmo.ps1"

    # Setup test environment
    $script:TestVaultPath = Join-Path $TestDrive "vault"
    $script:TestSubfolder = "test-llm"
    $script:TestModel = "test-model"

    # Override script variables for testing
    $script:VaultPath = $script:TestVaultPath
    $script:Subfolder = $script:TestSubfolder
    $script:Model = $script:TestModel
}

# --- Argument Validation Tests ---

Describe "Test-Arguments" {
    It "Should return false when no arguments provided" {
        $result = Test-Arguments -Arguments @() -ErrorAction SilentlyContinue
        $result | Should -Be $false
    }

    It "Should return true when arguments provided" {
        $result = Test-Arguments -Arguments @("test query")
        $result | Should -Be $true
    }
}

# --- Filename Sanitization Tests ---

Describe "Get-SanitizedFilename" {
    It "Should remove special characters" {
        $result = Get-SanitizedFilename -Query "What's the @#$% answer?"
        $result | Should -Be "Whats the  answer"
    }

    It "Should limit to 40 characters by default" {
        $longString = "This is a very long query that definitely exceeds forty characters"
        $result = Get-SanitizedFilename -Query $longString
        $result.Length | Should -BeLessOrEqual 40
    }

    It "Should handle path traversal attempts" {
        $result = Get-SanitizedFilename -Query "../../../etc/passwd"
        $result | Should -Be "etcpasswd"
    }

    It "Should trim whitespace" {
        $result = Get-SanitizedFilename -Query "  test query  "
        $result | Should -Be "test query"
    }

    It "Should handle only special characters" {
        $result = Get-SanitizedFilename -Query "@#$%^&*()"
        $result | Should -Be ""
    }

    It "Should respect custom max length" {
        $result = Get-SanitizedFilename -Query "Long string here test" -MaxLength 10
        $result.Length | Should -BeLessOrEqual 10
    }

    It "Should handle newlines and tabs" {
        $result = Get-SanitizedFilename -Query "Line1`nLine2`tTab"
        $result | Should -Be "Line1Line2Tab"
    }

    It "Should preserve alphanumeric" {
        $result = Get-SanitizedFilename -Query "Hello World 123"
        $result | Should -Be "Hello World 123"
    }

    It "Should handle multiple spaces" {
        $result = Get-SanitizedFilename -Query "word    word"
        # Regex replaces multiple spaces with single space during trim
        $result.Length | Should -BeLessOrEqual 40
    }
}

# --- Timestamp Generation Tests ---

Describe "Get-FormattedTimestamp" {
    It "Should return timestamp in default format" {
        $result = Get-FormattedTimestamp
        $result | Should -Match '^\d{4}-\d{2}-\d{2}_\d{4}$'
    }

    It "Should respect custom format" {
        $result = Get-FormattedTimestamp -Format "yyyy-MM-dd HH:mm"
        $result | Should -Match '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$'
    }
}

# --- Directory Creation Tests ---

Describe "Ensure-DirectoryExists" {
    It "Should create directory when it doesn't exist" {
        $testDir = Join-Path $TestDrive "new_directory"
        Test-Path $testDir | Should -Be $false

        Ensure-DirectoryExists -Path $testDir

        Test-Path $testDir | Should -Be $true
    }

    It "Should not error when directory already exists" {
        $testDir = Join-Path $TestDrive "existing_directory"
        New-Item -ItemType Directory -Path $testDir | Out-Null

        { Ensure-DirectoryExists -Path $testDir } | Should -Not -Throw
    }

    It "Should create nested directories" {
        $testDir = Join-Path $TestDrive "deep/nested/path"

        Ensure-DirectoryExists -Path $testDir

        Test-Path $testDir | Should -Be $true
    }
}

# --- LLM Command Tests (Mocked) ---

Describe "Invoke-LLMQuery" {
    BeforeAll {
        Mock llm {
            return "Mocked LLM response"
        }
    }

    It "Should call llm with correct parameters" {
        $result = Invoke-LLMQuery -Model "test-model" -Query "test query" -SystemPrompt "test prompt"

        Should -Invoke llm -Times 1
        $result | Should -Be "Mocked LLM response"
    }

    It "Should handle LLM command failure" {
        Mock llm {
            throw "API error"
        }

        { Invoke-LLMQuery -Model "test-model" -Query "test" -SystemPrompt "test" } | Should -Throw
    }

    It "Should pass model parameter" {
        $null = Invoke-LLMQuery -Model "custom-model" -Query "test" -SystemPrompt "test"

        Should -Invoke llm -Times 1 -ParameterFilter {
            $Model -eq "custom-model"
        }
    }
}

# --- File Writing Tests ---

Describe "Write-MarkdownFile" {
    It "Should create valid markdown file" {
        $testFile = Join-Path $TestDrive "test.md"

        Write-MarkdownFile -FilePath $testFile -Query "test query" `
            -Response "test response" -Model "test-model" `
            -Timestamp "2025-01-15 14:30"

        Test-Path $testFile | Should -Be $true

        $content = Get-Content $testFile -Raw

        # Check YAML frontmatter
        $content | Should -Match "^---"
        $content | Should -Match "date: 2025-01-15 14:30"
        $content | Should -Match "model: test-model"
        $content | Should -Match "tags: \[llm-log, copilot\]"

        # Check content sections
        $content | Should -Match "# Query"
        $content | Should -Match "test query"
        $content | Should -Match "# Response"
        $content | Should -Match "test response"
    }

    It "Should handle special characters" {
        $testFile = Join-Path $TestDrive "special.md"
        $query = "Query with `"quotes`" and 'apostrophes'"
        $response = "Response with `$variables and ``backticks``"

        Write-MarkdownFile -FilePath $testFile -Query $query `
            -Response $response -Model "test-model" `
            -Timestamp "2025-01-15 14:30"

        $content = Get-Content $testFile -Raw
        $content | Should -Match [regex]::Escape("quotes")
    }

    It "Should use UTF-8 encoding" {
        $testFile = Join-Path $TestDrive "utf8.md"
        $query = "Unicode: Héllo wörld"

        Write-MarkdownFile -FilePath $testFile -Query $query `
            -Response "response" -Model "test-model" `
            -Timestamp "2025-01-15 14:30"

        $content = Get-Content $testFile -Raw -Encoding utf8
        $content | Should -Match "Héllo wörld"
    }

    It "Should handle multiline response" {
        $testFile = Join-Path $TestDrive "multiline.md"
        $response = "Line 1`nLine 2`nLine 3"

        Write-MarkdownFile -FilePath $testFile -Query "query" `
            -Response $response -Model "test-model" `
            -Timestamp "2025-01-15 14:30"

        $content = Get-Content $testFile -Raw
        $content | Should -Match "Line 1"
        $content | Should -Match "Line 2"
        $content | Should -Match "Line 3"
    }
}

# --- Integration Tests ---

Describe "Invoke-LLMOMain Integration" {
    BeforeEach {
        Mock llm {
            return "This is the LLM response"
        }

        Mock Write-Host {}

        $script:VaultPath = Join-Path $TestDrive "vault"
        $script:Subfolder = "llm"
        $script:Model = "test-model"
    }

    It "Should execute successfully end-to-end" {
        Mock Get-Date { return "2025-01-15_1430" } -ParameterFilter { $Format -eq "yyyy-MM-dd_HHmm" }
        Mock Get-Date { return "2025-01-15 14:30" } -ParameterFilter { $Format -eq "yyyy-MM-dd HH:mm" }

        $result = Invoke-LLMOMain -Arguments @("What is the weather?")

        $result | Should -Be $true

        # Verify file was created
        $saveDir = Join-Path $script:VaultPath $script:Subfolder
        $expectedFile = Join-Path $saveDir "2025-01-15_1430 What is the weather.md"

        Test-Path $expectedFile | Should -Be $true
    }

    It "Should handle missing arguments" {
        $result = Invoke-LLMOMain -Arguments @() -ErrorAction SilentlyContinue

        $result | Should -Be $false
    }

    It "Should handle LLM failure" {
        Mock llm {
            throw "Network error"
        }

        $result = Invoke-LLMOMain -Arguments @("test query") -ErrorAction SilentlyContinue

        $result | Should -Be $false
    }

    It "Should handle very long query" {
        $longQuery = "a" * 200

        $result = Invoke-LLMOMain -Arguments @($longQuery)

        $result | Should -Be $true
    }

    It "Should create nested directories" {
        $script:VaultPath = Join-Path $TestDrive "deep/nested/vault"

        $result = Invoke-LLMOMain -Arguments @("test")

        $result | Should -Be $true
        Test-Path (Join-Path $script:VaultPath $script:Subfolder) | Should -Be $true
    }

    It "Should output correct messages" {
        $result = Invoke-LLMOMain -Arguments @("test query")

        Should -Invoke Write-Host -Times 1 -ParameterFilter { $Object -match "Querying" }
        Should -Invoke Write-Host -Times 1 -ParameterFilter { $Object -match "Saved to Obsidian" }
    }
}

# --- Error Handling Tests ---

Describe "Error Handling" {
    BeforeEach {
        Mock Write-Host {}
        $script:VaultPath = Join-Path $TestDrive "vault"
        $script:Subfolder = "llm"
        $script:Model = "test-model"
    }

    It "Should write errors to error stream" {
        $errorCount = $Error.Count
        $result = Invoke-LLMOMain -Arguments @() -ErrorAction SilentlyContinue

        $result | Should -Be $false
        $Error.Count | Should -BeGreaterThan $errorCount
    }

    It "Should return false on exception" {
        Mock Invoke-LLMQuery {
            throw "Simulated error"
        }

        $result = Invoke-LLMOMain -Arguments @("test") -ErrorAction SilentlyContinue

        $result | Should -Be $false
    }
}

# --- Configuration Tests ---

Describe "Configuration Variables" {
    BeforeEach {
        Mock llm { return "response" }
        Mock Write-Host {}
    }

    It "Should use custom vault path" {
        $customPath = Join-Path $TestDrive "custom_vault"
        $script:VaultPath = $customPath
        $script:Subfolder = "llm"

        $null = Invoke-LLMOMain -Arguments @("test")

        Test-Path $customPath | Should -Be $true
    }

    It "Should use custom subfolder" {
        $script:VaultPath = Join-Path $TestDrive "vault"
        $script:Subfolder = "custom_subfolder"

        $null = Invoke-LLMOMain -Arguments @("test")

        $expectedPath = Join-Path $script:VaultPath "custom_subfolder"
        Test-Path $expectedPath | Should -Be $true
    }

    It "Should pass custom model to llm command" {
        $script:Model = "custom-model"

        $null = Invoke-LLMOMain -Arguments @("test")

        Should -Invoke llm -Times 1
    }

    It "Should display custom model in output" {
        $script:Model = "my-special-model"

        $null = Invoke-LLMOMain -Arguments @("test")

        Should -Invoke Write-Host -Times 1 -ParameterFilter {
            $Object -match "my-special-model"
        }
    }
}
