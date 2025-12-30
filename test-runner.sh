#!/bin/bash

set -e

echo "==================================="
echo "Running BATS tests for llmo.sh"
echo "==================================="
echo ""

# Check if bats is installed
if ! command -v bats &> /dev/null; then
    echo "❌ Error: BATS is not installed"
    echo ""
    echo "Install with:"
    echo "  macOS:    brew install bats-core"
    echo "  Linux:    sudo apt-get install bats"
    echo ""
    echo "Or manual installation:"
    echo "  git clone https://github.com/bats-core/bats-core.git"
    echo "  cd bats-core"
    echo "  sudo ./install.sh /usr/local"
    exit 1
fi

echo "✓ BATS found: $(command -v bats)"
echo ""

# Check if helper libraries are available (optional but recommended)
if [ ! -d "tests/bash/test_helper/bats-support" ]; then
    echo "⚠️  BATS helper libraries not found (optional, but recommended)"
    echo ""
    echo "To install helper libraries for better assertions:"
    echo "  mkdir -p tests/bash/test_helper"
    echo "  cd tests/bash/test_helper"
    echo "  git clone https://github.com/bats-core/bats-support"
    echo "  git clone https://github.com/bats-core/bats-assert"
    echo "  git clone https://github.com/bats-core/bats-file"
    echo ""
    echo "Continuing with basic assertions..."
    echo ""
fi

# Run tests
echo "Running tests..."
echo ""

if bats tests/bash/llmo.bats; then
    echo ""
    echo "==================================="
    echo "✅ All tests passed!"
    echo "==================================="
    exit 0
else
    echo ""
    echo "==================================="
    echo "❌ Some tests failed"
    echo "==================================="
    exit 1
fi
