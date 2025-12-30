#!/bin/bash

# --- CONFIGURATION ---
# Replace this with the ACTUAL path to your Obsidian vault
VAULT_PATH="$HOME/Documents/Default"
SUBFOLDER="llm"
SAVE_DIR="$VAULT_PATH/$SUBFOLDER"

MODEL="gpt-5-nano"

# Ensure the directory exists
mkdir -p "$SAVE_DIR"

if [ -z "$1" ]; then
    echo "Usage: ./llmo.sh 'Your prompt here'"
    exit 1
fi

SYSTEM_PROMPT="Write your output in Markdown"
QUERY="$1"
# Format title for Obsidian (remove special chars, limit length)
SAFE_TITLE=$(echo "$QUERY" | tr -dc '[:alnum:]\n ' | head -c 40 | xargs)
TIMESTAMP=$(date +"%Y-%m-%d_%H%M")
FILE_NAME="${TIMESTAMP} ${SAFE_TITLE}.md"
FILE_PATH="$SAVE_DIR/$FILE_NAME"

echo "Querying $MODEL..."
RESPONSE=$(llm -m "$MODEL" "$QUERY" -s "$SYSTEM_PROMPT")

echo $RESPONSE

# Write to Markdown file with Obsidian-friendly properties
cat <<EOF > "$FILE_PATH"
---
date: $(date +"%Y-%m-%d %H:%M")
model: $MODEL
tags: [llm]
---
# Query
$QUERY

---
# Response
$RESPONSE
EOF

echo "Saved to Obsidian: [[$FILE_NAME]]"
