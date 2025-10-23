#!/bin/bash

# Flaire Test Runner Script
# This script runs all tests for the Flaire AI Study Platform

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to check prerequisites
check_prerequisites() {
    print_status "Checking prerequisites..."
    
    if ! command_exists flutter; then
        print_error "Flutter is not installed. Please install Flutter first."
        exit 1
    fi
    
    if ! command_exists dart; then
        print_error "Dart is not installed. Please install Dart first."
        exit 1
    fi
    
    print_success "All prerequisites are installed"
}

# Function to run unit tests
run_unit_tests() {
    print_status "Running unit tests..."
    
    # Run all unit tests
    flutter test test/unit/ || {
        print_error "Unit tests failed"
        return 1
    }
    
    print_success "Unit tests completed successfully"
}

# Function to run widget tests
run_widget_tests() {
    print_status "Running widget tests..."
    
    # Run all widget tests
    flutter test test/widgets/ || {
        print_error "Widget tests failed"
        return 1
    }
    
    print_success "Widget tests completed successfully"
}

# Function to run integration tests
run_integration_tests() {
    print_status "Running integration tests..."
    
    # Run all integration tests
    flutter test test/integration/ || {
        print_error "Integration tests failed"
        return 1
    }
    
    print_success "Integration tests completed successfully"
}

# Function to run service tests
run_service_tests() {
    print_status "Running service tests..."
    
    # Run all service tests
    flutter test test/services/ || {
        print_error "Service tests failed"
        return 1
    }
    
    print_success "Service tests completed successfully"
}

# Function to run screen tests
run_screen_tests() {
    print_status "Running screen tests..."
    
    # Run all screen tests
    flutter test test/screens/ || {
        print_error "Screen tests failed"
        return 1
    }
    
    print_success "Screen tests completed successfully"
}

# Function to run all tests
run_all_tests() {
    print_status "Running all tests..."
    
    # Run all tests
    flutter test || {
        print_error "Some tests failed"
        return 1
    }
    
    print_success "All tests completed successfully"
}

# Function to run tests with coverage
run_tests_with_coverage() {
    print_status "Running tests with coverage..."
    
    # Run tests with coverage
    flutter test --coverage || {
        print_error "Tests with coverage failed"
        return 1
    }
    
    # Generate coverage report
    if command_exists genhtml; then
        print_status "Generating coverage report..."
        genhtml coverage/lcov.info -o coverage/html
        print_success "Coverage report generated in coverage/html/"
    else
        print_warning "genhtml not found. Install lcov to generate HTML coverage report."
    fi
    
    print_success "Tests with coverage completed successfully"
}

# Function to run specific test file
run_specific_test() {
    local test_file="$1"
    
    if [ -z "$test_file" ]; then
        print_error "Please specify a test file"
        return 1
    fi
    
    if [ ! -f "$test_file" ]; then
        print_error "Test file not found: $test_file"
        return 1
    fi
    
    print_status "Running specific test: $test_file"
    
    flutter test "$test_file" || {
        print_error "Test failed: $test_file"
        return 1
    }
    
    print_success "Test completed successfully: $test_file"
}

# Function to run tests in watch mode
run_tests_watch() {
    print_status "Running tests in watch mode..."
    
    flutter test --watch || {
        print_error "Tests in watch mode failed"
        return 1
    }
}

# Function to clean test artifacts
clean_tests() {
    print_status "Cleaning test artifacts..."
    
    # Clean Flutter
    flutter clean
    
    # Remove coverage directory
    if [ -d "coverage" ]; then
        rm -rf coverage
        print_success "Coverage directory removed"
    fi
    
    # Remove test artifacts
    find . -name "*.g.dart" -delete
    find . -name "*.freezed.dart" -delete
    find . -name "*.mocks.dart" -delete
    
    print_success "Test artifacts cleaned"
}

# Function to generate test mocks
generate_mocks() {
    print_status "Generating test mocks..."
    
    # Generate mocks using mockito
    dart run build_runner build --delete-conflicting-outputs || {
        print_error "Failed to generate mocks"
        return 1
    }
    
    print_success "Test mocks generated successfully"
}

# Function to show test coverage
show_coverage() {
    print_status "Showing test coverage..."
    
    if [ ! -f "coverage/lcov.info" ]; then
        print_error "Coverage file not found. Run tests with coverage first."
        return 1
    fi
    
    if command_exists lcov; then
        lcov --summary coverage/lcov.info
    else
        print_warning "lcov not found. Install lcov to view coverage summary."
    fi
}

# Function to run performance tests
run_performance_tests() {
    print_status "Running performance tests..."
    
    # Run performance tests
    flutter test test/performance/ || {
        print_error "Performance tests failed"
        return 1
    }
    
    print_success "Performance tests completed successfully"
}

# Function to run security tests
run_security_tests() {
    print_status "Running security tests..."
    
    # Run security tests
    flutter test test/security/ || {
        print_error "Security tests failed"
        return 1
    }
    
    print_success "Security tests completed successfully"
}

# Function to show help
show_help() {
    echo "Flaire Test Runner"
    echo ""
    echo "Usage: $0 [command] [options]"
    echo ""
    echo "Commands:"
    echo "  unit                    Run unit tests"
    echo "  widget                  Run widget tests"
    echo "  integration             Run integration tests"
    echo "  service                 Run service tests"
    echo "  screen                  Run screen tests"
    echo "  all                     Run all tests"
    echo "  coverage                Run tests with coverage"
    echo "  specific <file>         Run specific test file"
    echo "  watch                   Run tests in watch mode"
    echo "  clean                   Clean test artifacts"
    echo "  mocks                   Generate test mocks"
    echo "  show-coverage           Show test coverage"
    echo "  performance             Run performance tests"
    echo "  security                Run security tests"
    echo "  help                    Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 unit                 # Run unit tests"
    echo "  $0 coverage             # Run tests with coverage"
    echo "  $0 specific test/services/auth_service_test.dart"
    echo "  $0 watch                # Run tests in watch mode"
}

# Main function
main() {
    local command="$1"
    local argument="$2"
    
    case "$command" in
        "unit")
            check_prerequisites
            run_unit_tests
            ;;
        "widget")
            check_prerequisites
            run_widget_tests
            ;;
        "integration")
            check_prerequisites
            run_integration_tests
            ;;
        "service")
            check_prerequisites
            run_service_tests
            ;;
        "screen")
            check_prerequisites
            run_screen_tests
            ;;
        "all")
            check_prerequisites
            run_all_tests
            ;;
        "coverage")
            check_prerequisites
            run_tests_with_coverage
            ;;
        "specific")
            check_prerequisites
            run_specific_test "$argument"
            ;;
        "watch")
            check_prerequisites
            run_tests_watch
            ;;
        "clean")
            clean_tests
            ;;
        "mocks")
            generate_mocks
            ;;
        "show-coverage")
            show_coverage
            ;;
        "performance")
            check_prerequisites
            run_performance_tests
            ;;
        "security")
            check_prerequisites
            run_security_tests
            ;;
        "help"|"--help"|"-h")
            show_help
            ;;
        "")
            check_prerequisites
            run_all_tests
            ;;
        *)
            print_error "Unknown command: $command"
            show_help
            exit 1
            ;;
    esac
}

# Run main function with all arguments
main "$@"

