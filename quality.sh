#!/bin/bash

# Code Quality Check Script
# Usage: ./quality.sh [check|format]

set -e

BACKEND_DIR="backend"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored messages
print_status() {
    echo -e "${GREEN}[✓]${NC} $1"
}

print_error() {
    echo -e "${RED}[✗]${NC} $1"
}

print_info() {
    echo -e "${YELLOW}[i]${NC} $1"
}

# Check if dev dependencies are installed
check_deps() {
    print_info "Checking for dev dependencies..."
    if ! uv pip list | grep -q "black"; then
        print_error "Dev dependencies not found. Installing..."
        uv sync --extra dev
    fi
    print_status "Dev dependencies ready"
}

# Format code
format_code() {
    print_info "Formatting code with black and isort..."

    print_info "Running isort on $BACKEND_DIR..."
    uv run isort $BACKEND_DIR
    print_status "isort completed"

    print_info "Running black on $BACKEND_DIR..."
    uv run black $BACKEND_DIR
    print_status "black completed"

    print_status "Code formatting complete!"
}

# Check code quality
check_quality() {
    print_info "Running code quality checks..."

    local has_errors=0

    # Check black formatting
    print_info "Checking black formatting..."
    if uv run black --check $BACKEND_DIR; then
        print_status "Black formatting check passed"
    else
        print_error "Black formatting check failed"
        has_errors=1
    fi

    # Check isort
    print_info "Checking isort..."
    if uv run isort --check-only $BACKEND_DIR; then
        print_status "isort check passed"
    else
        print_error "isort check failed"
        has_errors=1
    fi

    # Run flake8
    print_info "Running flake8..."
    if uv run flake8 $BACKEND_DIR; then
        print_status "flake8 check passed"
    else
        print_error "flake8 check failed"
        has_errors=1
    fi

    # Run mypy
    print_info "Running mypy..."
    if uv run mypy $BACKEND_DIR; then
        print_status "mypy check passed"
    else
        print_error "mypy check failed (warnings may be acceptable)"
        has_errors=1
    fi

    if [ $has_errors -eq 0 ]; then
        print_status "All quality checks passed!"
        return 0
    else
        print_error "Some quality checks failed. Run './quality.sh format' to auto-fix formatting issues."
        return 1
    fi
}

# Main script
main() {
    check_deps

    case "${1:-check}" in
        format)
            format_code
            ;;
        check)
            check_quality
            ;;
        *)
            echo "Usage: $0 [check|format]"
            echo "  check  - Run all quality checks (default)"
            echo "  format - Auto-format code with black and isort"
            exit 1
            ;;
    esac
}

main "$@"
