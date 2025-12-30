#!/bin/bash

# --- CONFIGURATION ---
# These can be overridden via environment variables
VAULT_PATH="${VAULT_PATH:-$HOME/Documents/Default}"
SUBFOLDER="${SUBFOLDER:-llm}"
MODEL="${MODEL:-gpt-5-nano}"
SYSTEM_PROMPT="${SYSTEM_PROMPT:-Write your output in Markdown}"

# --- FUNCTIONS ---

# Validate command line arguments
validate_arguments() {
    if [ -z "$1" ]; then
        echo "Usage: ./llmo.sh 'Your prompt here'" >&2
        return 1
    fi
    return 0
}

# Sanitize query string to create a safe filename
sanitize_filename() {
    local query="$1"
    echo "$query" | tr -dc '[:alnum:]\n ' | head -c 40 | xargs
}

# Generate timestamp in the format YYYY-MM-DD_HHMM
generate_timestamp() {
    date +"%Y-%m-%d_%H%M"
}

# Generate formatted timestamp for frontmatter
generate_frontmatter_timestamp() {
    date +"%Y-%m-%d %H:%M"
}

# Call the LLM command
call_llm() {
    local model="$1"
    local query="$2"
    local system_prompt="$3"
    llm -m "$model" "$query" -s "$system_prompt"
}

# Ensure directory exists
ensure_directory() {
    local dir="$1"
    mkdir -p "$dir"
}

# Write markdown file with frontmatter
write_markdown_file() {
    local file_path="$1"
    local query="$2"
    local response="$3"
    local model="$4"
    local timestamp="$5"

    cat <<EOF > "$file_path"
---
date: $timestamp
model: $model
tags: [llm]
---
# Query
$query

---
# Response
$response
EOF
}

# Main function
main() {
    local query="$1"

    # Validate arguments
    if ! validate_arguments "$query"; then
        return 1
    fi

    # Setup paths
    local save_dir="$VAULT_PATH/$SUBFOLDER"
    if ! ensure_directory "$save_dir"; then
        echo "Error: Failed to create directory $save_dir" >&2
        return 1
    fi

    # Generate filename
    local safe_title
    safe_title=$(sanitize_filename "$query")
    local timestamp
    timestamp=$(generate_timestamp)
    local file_name="${timestamp} ${safe_title}.md"
    local file_path="$save_dir/$file_name"

    # Query LLM
    echo "Querying $MODEL..."
    local response
    if ! response=$(call_llm "$MODEL" "$query" "$SYSTEM_PROMPT"); then
        echo "Error: LLM query failed" >&2
        return 1
    fi

    echo "$response"

    # Write to file
    local frontmatter_timestamp
    frontmatter_timestamp=$(generate_frontmatter_timestamp)
    if ! write_markdown_file "$file_path" "$query" "$response" "$MODEL" "$frontmatter_timestamp"; then
        echo "Error: Failed to write file $file_path" >&2
        return 1
    fi

    echo "Saved to Obsidian: [[$file_name]]"
    return 0
}

# Only run main if script is executed (not sourced for testing)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
    exit $?
fi
