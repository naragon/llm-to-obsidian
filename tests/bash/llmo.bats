#!/usr/bin/env bats

# Load BATS helper libraries if available
if [ -d "$BATS_TEST_DIRNAME/test_helper/bats-support" ]; then
    load 'test_helper/bats-support/load'
    load 'test_helper/bats-assert/load'
    load 'test_helper/bats-file/load'
fi

# Setup/Teardown
setup() {
    # Create temporary test directory
    export TEST_TEMP_DIR="$(mktemp -d)"
    export VAULT_PATH="$TEST_TEMP_DIR/vault"
    export SUBFOLDER="test-llm"
    export MODEL="test-model"

    # Source the script (won't execute due to guard)
    source "$BATS_TEST_DIRNAME/../../llmo.sh"

    # Setup mocks directory
    export ORIGINAL_PATH="$PATH"
    export PATH="$TEST_TEMP_DIR/mocks:$PATH"
    mkdir -p "$TEST_TEMP_DIR/mocks"
}

teardown() {
    export PATH="$ORIGINAL_PATH"
    rm -rf "$TEST_TEMP_DIR"
}

# --- Argument Validation Tests ---

@test "validate_arguments: fails with no arguments" {
    run validate_arguments ""
    [ "$status" -eq 1 ]
    [[ "$output" == *"Usage:"* ]]
}

@test "validate_arguments: succeeds with valid argument" {
    run validate_arguments "test query"
    [ "$status" -eq 0 ]
}

# --- Filename Sanitization Tests ---

@test "sanitize_filename: removes special characters" {
    result=$(sanitize_filename "What's the @#\$% answer?")
    [ "$result" = "Whats the  answer" ]
}

@test "sanitize_filename: limits to 40 characters" {
    long_string="This is a very long query that definitely exceeds forty characters in total length"
    result=$(sanitize_filename "$long_string")
    [ ${#result} -le 40 ]
}

@test "sanitize_filename: handles path traversal" {
    result=$(sanitize_filename "../../../etc/passwd")
    [ "$result" = "etcpasswd" ]
}

@test "sanitize_filename: trims whitespace" {
    result=$(sanitize_filename "  test query  ")
    [ "$result" = "test query" ]
}

@test "sanitize_filename: handles only special characters" {
    result=$(sanitize_filename "@#\$%^&*()")
    [ "$result" = "" ]
}

@test "sanitize_filename: handles newlines and tabs" {
    result=$(sanitize_filename "Line1
Line2	Tab")
    [ "$result" = "Line1Line2Tab" ] || [ "$result" = "Line1 Line2 Tab" ]
}

@test "sanitize_filename: handles multiple spaces" {
    result=$(sanitize_filename "word    word")
    [ "$result" = "word word" ]
}

@test "sanitize_filename: preserves alphanumeric" {
    result=$(sanitize_filename "Hello World 123")
    [ "$result" = "Hello World 123" ]
}

# --- Timestamp Generation Tests ---

@test "generate_timestamp: returns correct format" {
    result=$(generate_timestamp)
    [[ "$result" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{4}$ ]]
}

@test "generate_frontmatter_timestamp: returns correct format" {
    result=$(generate_frontmatter_timestamp)
    [[ "$result" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}$ ]]
}

# --- Directory Creation Tests ---

@test "ensure_directory: creates non-existent directory" {
    test_dir="$TEST_TEMP_DIR/new_dir"
    [ ! -d "$test_dir" ]

    run ensure_directory "$test_dir"
    [ "$status" -eq 0 ]
    [ -d "$test_dir" ]
}

@test "ensure_directory: succeeds when directory exists" {
    test_dir="$TEST_TEMP_DIR/existing_dir"
    mkdir -p "$test_dir"

    run ensure_directory "$test_dir"
    [ "$status" -eq 0 ]
}

@test "ensure_directory: creates nested directories" {
    test_dir="$TEST_TEMP_DIR/deep/nested/path"

    run ensure_directory "$test_dir"
    [ "$status" -eq 0 ]
    [ -d "$test_dir" ]
}

# --- LLM Command Tests (Mocked) ---

@test "call_llm: executes llm command successfully" {
    # Create mock llm command
    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "Mock LLM Response"
exit 0
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    result=$(call_llm "test-model" "test query" "test system")
    [ "$result" = "Mock LLM Response" ]
}

@test "call_llm: handles command failure" {
    # Create failing mock
    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "Error: API key invalid" >&2
exit 1
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    run call_llm "test-model" "test query" "test system"
    [ "$status" -eq 1 ]
}

@test "call_llm: passes arguments correctly" {
    # Create mock that echoes arguments
    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "Args: $@"
exit 0
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    result=$(call_llm "my-model" "my query" "my prompt")
    [[ "$result" == *"my-model"* ]]
    [[ "$result" == *"my query"* ]]
}

# --- File Writing Tests ---

@test "write_markdown_file: creates valid markdown file" {
    test_file="$TEST_TEMP_DIR/test.md"

    write_markdown_file "$test_file" "test query" "test response" "test-model" "2025-01-15 14:30"

    [ -f "$test_file" ]

    # Check YAML frontmatter
    grep -q "^---$" "$test_file"
    grep -q "date: 2025-01-15 14:30" "$test_file"
    grep -q "model: test-model" "$test_file"
    grep -q "tags: \[llm\]" "$test_file"

    # Check content sections
    grep -q "# Query" "$test_file"
    grep -q "test query" "$test_file"
    grep -q "# Response" "$test_file"
    grep -q "test response" "$test_file"
}

@test "write_markdown_file: handles special characters in query" {
    test_file="$TEST_TEMP_DIR/special.md"
    query="Query with \"quotes\" and 'apostrophes'"

    write_markdown_file "$test_file" "$query" "response" "test-model" "2025-01-15 14:30"

    [ -f "$test_file" ]
    grep -F "$query" "$test_file"
}

@test "write_markdown_file: handles multiline response" {
    test_file="$TEST_TEMP_DIR/multiline.md"
    response="Line 1
Line 2
Line 3"

    write_markdown_file "$test_file" "query" "$response" "test-model" "2025-01-15 14:30"

    [ -f "$test_file" ]
    grep -q "Line 1" "$test_file"
    grep -q "Line 2" "$test_file"
    grep -q "Line 3" "$test_file"
}

# --- Integration Tests ---

@test "main: successful end-to-end execution" {
    # Setup mock llm
    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "This is the LLM response to your query"
exit 0
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    # Mock date for predictable output
    date() {
        if [[ "$1" == "+%Y-%m-%d_%H%M" ]]; then
            echo "2025-01-15_1430"
        else
            echo "2025-01-15 14:30"
        fi
    }
    export -f date

    run main "What is the weather?"

    [ "$status" -eq 0 ]
    [[ "$output" == *"Querying test-model"* ]]
    [[ "$output" == *"Saved to Obsidian:"* ]]

    # Verify file was created
    expected_file="$VAULT_PATH/$SUBFOLDER/2025-01-15_1430 What is the weather.md"
    [ -f "$expected_file" ]
}

@test "main: handles LLM failure gracefully" {
    # Setup failing mock
    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "Error: Network timeout" >&2
exit 1
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    run main "test query"
    [ "$status" -eq 1 ]
    [[ "$output" == *"Error"* ]]
}

@test "main: handles missing argument" {
    run main ""
    [ "$status" -eq 1 ]
    [[ "$output" == *"Usage:"* ]]
}

@test "main: handles very long query" {
    # Setup mock
    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "Response to long query"
exit 0
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    long_query="$(printf 'a%.0s' {1..200})"
    run main "$long_query"

    [ "$status" -eq 0 ]
}

# --- Configuration Tests ---

@test "configuration: uses custom VAULT_PATH" {
    custom_vault="$TEST_TEMP_DIR/custom_vault"
    export VAULT_PATH="$custom_vault"

    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "response"
exit 0
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    run main "test"
    [ "$status" -eq 0 ]
    [ -d "$custom_vault/$SUBFOLDER" ]
}

@test "configuration: uses custom SUBFOLDER" {
    export SUBFOLDER="custom_folder"

    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "response"
exit 0
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    run main "test"
    [ "$status" -eq 0 ]
    [ -d "$VAULT_PATH/custom_folder" ]
}

@test "configuration: uses custom MODEL" {
    export MODEL="custom-model"

    cat > "$TEST_TEMP_DIR/mocks/llm" <<'EOF'
#!/bin/bash
echo "response"
exit 0
EOF
    chmod +x "$TEST_TEMP_DIR/mocks/llm"

    run main "test"
    [ "$status" -eq 0 ]
    [[ "$output" == *"custom-model"* ]]
}
