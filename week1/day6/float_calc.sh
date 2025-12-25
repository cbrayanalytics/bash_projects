#!/usr/bin/env bash
#
# float_calc.sh - Floating-point arithmetic calculator using bc
#
# This script performs basic and advanced mathematical operations with
# configurable decimal precision. It supports standard arithmetic operations
# as well as trigonometric functions, compound interest calculations, and
# square root computations.
#
# Dependencies: bc (basic calculator)
#
# Author: Casey Bray
# Version: 1.0

## ========================================
## CONFIGURATION & GLOBALS
## ========================================

# Default number of decimal places for calculations
DEFAULT_SCALE=2

## ========================================
## HELPER FUNCTIONS ⚙️
## ========================================

# display_usage
# Prints usage information, supported operations, and examples to stdout.
# This function is called when the user requests help or provides invalid arguments.
display_usage() {
    cat <<EOF
Usage: 📊
  ./float_calc.sh <number1> <operator> <number2> [precision]

Operators: + - * /
Precision: Number of decimal places (default: 2)

Examples:
  ./float_calc.sh 10 / 3
  ./float_calc.sh 10 / 3 4
  ./float_calc.sh 22 / 7 4
  ./float_calc.sh 3.14 '*' 2.5

Bonus features:
  ./float_calc.sh --sin 0.5       # Sine function
  ./float_calc.sh --cos 0         # Cosine function
  ./float_calc.sh --compound <principal> <rate> <years>
EOF
}

# display_error
# Prints a formatted error message to stdout.
#
# Arguments:
#   $1 - Error message string to display
display_error() {
    local message="$1"
    printf "❌ Error: %s\n" "${message}"
}

# is_number
# Validates whether a string represents a valid numeric value.
# Accepts integers and floating-point numbers with optional +/- prefix.
#
# Arguments:
#   $1 - String to validate
#
# Returns:
#   0 (success) if valid number, 1 (failure) otherwise
#
# Examples:
#   is_number "42"      # returns 0
#   is_number "-3.14"   # returns 0
#   is_number "abc"     # returns 1
is_number() {
    local number="$1"

    # Pattern matches: optional sign, digits, optional decimal point + digits
    if [[ "$number" =~ ^[+-]?[0-9]+(\.[0-9]+)?$ ]]; then
        return 0
    else
        return 1
    fi
}

# validate_operator
# Checks if the provided operator is one of the four supported arithmetic operators.
#
# Arguments:
#   $1 - Operator character to validate
#
# Returns:
#   0 if operator is valid (+, -, *, /), 1 otherwise
validate_operator() {
    local op="$1"

    # Character class with hyphen at end to avoid range interpretation
    if [[ "$op" =~ ^[-+*/]$ ]]; then
        return 0
    else
        return 1
    fi
}

# validate_precision
# Ensures the precision value is a non-negative integer.
#
# Arguments:
#   $1 - Precision value to validate
#
# Returns:
#   0 if valid non-negative integer, 1 otherwise
validate_precision() {
    local precision="$1"

    if [[ "$precision" =~ ^[0-9]+$ ]]; then
        return 0
    else
        return 1
    fi
}


## ========================================
## CORE CALCULATION FUNCTIONS 🧮
## ========================================

# calculate_integer_result
# Performs integer arithmetic using Bash's built-in arithmetic expansion.
# Results are truncated (no rounding) since this uses integer division.
#
# Arguments:
#   $1 - First operand
#   $2 - Operator (+, -, *, /)
#   $3 - Second operand
#
# Outputs:
#   Prints the integer result to stdout
#
# Exits:
#   Exits with code 1 if division by zero is attempted
calculate_integer_result() {
    local num="$1"
    local operator="$2"
    local num2="$3"

    case "$operator" in
        '+') echo "$((num + num2))" ;;
        '-') echo "$((num - num2))" ;;
        '*') echo "$((num * num2))" ;;
        '/')
            # Guard against division by zero
            if [[ "${num2}" -eq 0 ]]; then
                display_error "Division by zero"
                exit 1
            fi
            echo "$((num / num2))" ;;
    esac
}

# calculate_float_result
# Performs floating-point arithmetic using the bc calculator.
# Results are formatted to the specified decimal precision using printf.
#
# Arguments:
#   $1 - First operand (float or int)
#   $2 - Operator (+, -, *, /)
#   $3 - Second operand (float or int)
#   $4 - Decimal precision (scale)
#
# Outputs:
#   Prints the formatted floating-point result to stdout
#
# Exits:
#   Exits with code 1 if bc fails to calculate the expression
calculate_float_result() {
    local num="$1"
    local operator="$2"
    local num2="$3"
    local scale="$4"

    # Build the arithmetic expression for bc
    local expression="${num} ${operator} ${num2}"
    local bc_command="scale=${scale}; ${expression}"

    # Execute calculation via bc
    local result=$(echo "${bc_command}" | bc)

    # Validate that bc returned a result
    if [[ "${result}" == "" ]]; then
        display_error "Failed to calculate expression"
        exit 1
    fi

    # Format result to exact precision using printf (handles scale properly for all operations)
    printf "%.${scale}f\n" "${result}"
}

# perform_basic_operation
# Orchestrates a complete calculation workflow: validates inputs, computes both
# integer and floating-point results, and displays a comparison between the two.
# Also includes special messaging for notable calculations (e.g., approximation of π).
#
# Arguments:
#   $1 - First operand
#   $2 - Operator
#   $3 - Second operand
#   $4 - Decimal precision
#
# Outputs:
#   Prints formatted results and explanatory notes to stdout
perform_basic_operation() {
    local num="$1"
    local operator="$2"
    local num2="$3"
    local scale="$4"

    printf "Operation: %s %s %s\n" "${num}" "${operator}" "${num2}"

    # Convert floats to integers for integer arithmetic comparison
    local int1="$(printf "%.0f" "$num")"
    local int2="$(printf "%.0f" "$num2")"
    local int_result=$(calculate_integer_result "${int1}" "${operator}" "${int2}")

    # Perform floating-point calculation
    local float_result=$(calculate_float_result "${num}" "${operator}" "${num2}" "${scale}")

    # Display both results for educational comparison
    printf "Integer Result: %s\n" "$int_result"
    printf "Float Result: %s (scale=%s)\n" "${float_result}" "$scale"
    printf "\n"

    # Explain difference if results diverge
    if [[ "${int_result}" != ${float_result} ]]; then
        printf "Note: Integer division truncates decimal places\n"
    fi

    # Special case: 22/7 is a common approximation of π
    if [[ ${num} == 22 && ${operator} == "/" && ${num2} == 7 ]]; then
        printf "\nApproximation of π: %s\n" "${float_result}"
    fi
}

## ========================================
## ADVANCED FUNCTIONS 🎁
## ========================================

# calculate_sine
# Computes the sine of an angle (in radians) using bc's math library.
#
# Arguments:
#   $1 - Angle in radians
#   $2 - Decimal precision (scale)
#
# Outputs:
#   Displays formatted sine result with explanatory note about radians
calculate_sine() {
    local angle="$1"
    local scale="$2"

    # bc -l enables math library (provides s() for sine)
    local bc_command="scale=${scale}; s( ${angle} )"
    local result=$(echo "${bc_command}" | bc -l)

    cat <<EOF
Sine Function: sin(${angle})
Result: ${result} (scale=${scale})

Note: Angle is in radians. π ≈ 3.14159
EOF
}

# calculate_cosine
# Computes the cosine of an angle (in radians) using bc's math library.
#
# Arguments:
#   $1 - Angle in radians
#   $2 - Decimal precision (scale)
#
# Outputs:
#   Displays formatted cosine result
calculate_cosine() {
    local angle="$1"
    local scale="$2"

    # bc -l enables math library (provides c() for cosine)
    local bc_command="scale=${scale}; c(${angle})"
    local result=$(echo "${bc_command}" | bc -l)

    cat <<EOF
Cosine Function: cos(${angle})
Result: ${result} (scale=${scale})
EOF
}

# calculate_tangent
# Computes the tangent of an angle (in radians) using bc's math library.
# Implemented as sine/cosine ratio.
#
# Arguments:
#   $1 - Angle in radians
#   $2 - Decimal precision (scale)
#
# Outputs:
#   Displays formatted tangent result
calculate_tangent() {
    local angle="$1"
    local scale="$2"

    # Tangent is computed as sin(x) / cos(x)
    local bc_command="scale=${scale}; s(${angle}) / c(${angle})"
    local result=$(echo "${bc_command}" | bc -l)

    cat <<EOF
Tangent Function: tan(${angle})
Result: ${result} (scale=${scale})
EOF
}

# calculate_compound_interest
# Computes compound interest using the formula: A = P(1 + r)^t
# where A = final amount, P = principal, r = rate (as decimal), t = time in years
#
# Arguments:
#   $1 - Principal amount (initial investment)
#   $2 - Annual interest rate (as percentage, e.g., 5 for 5%)
#   $3 - Time period in years
#   $4 - Decimal precision (scale)
#
# Outputs:
#   Displays formatted breakdown of principal, rate, time, final amount, and interest earned
calculate_compound_interest() {
    local principal="$1"
    local rate="$2"
    local years="$3"
    local scale="$4"

    # Convert percentage rate to decimal (e.g., 5% → 0.05)
    local decimal_rate=$(echo "scale=${scale}; ${rate} / 100" | bc -l)

    # Build compound interest formula: P * (1 + r)^t
    local bc_formula="${principal} * (1 + ${decimal_rate}) ^ ${years}"
    local bc_command="scale=${scale}; ${bc_formula}"
    local amount=$(echo "${bc_command}" | bc)

    # Calculate interest earned (final amount - principal)
    local interest=$(echo "scale=${scale}; ${amount} - ${principal}" | bc)

    cat <<EOF
💰 Compound Interest Calculator
================================
Principal:    ${principal}
Rate:         ${rate}%
Time:         ${years} years
Final Amount: ${amount}
Interest:     ${interest}
EOF
}

# calculate_square_root
# Computes the square root of a non-negative number using bc's sqrt() function.
#
# Arguments:
#   $1 - Number to find square root of
#   $2 - Decimal precision (scale)
#
# Outputs:
#   Displays formatted square root result
#
# Exits:
#   Exits with code 1 if input is negative
calculate_square_root() {
    local number="$1"
    local scale="$2"

    # Square root undefined for negative real numbers
    if [[ "${number}" -lt 0 ]]; then
        display_error "Cannot calculate square root of negative number"
        exit 1
    fi

    # bc -l enables math library (provides sqrt() function)
    local bc_command="scale=${scale}; sqrt(${number})"
    local result=$(echo "${bc_command}" | bc -l)

    cat <<EOF
Square Root: √${number}
Result: ${result} (scale=${scale})
EOF
}

## ========================================
## MAIN LOGIC 🚀
## ========================================

# main
# Entry point for the script. Parses command-line arguments, routes to appropriate
# functions based on operation type (basic arithmetic vs. advanced features), and
# performs input validation before executing calculations.
#
# Arguments:
#   $@ - All command-line arguments passed to the script
#
# Exits:
#   Exits with code 0 on success, 1 on any error condition
main() {
    # Check for bonus feature flags (prefixed with --)
    if [[ "$1" =~ ^--* ]]; then
        feature="$1"

        case "$feature" in
            --sin)
                # Sine function requires at least an angle argument
                if [[ "$#" -lt 2 ]]; then
                    display_error "Sine requires an angle argument"
                    display_usage
                    exit 1
                fi

                angle="$2"
                # Use default scale if not provided
                if [[ "$3" == "" ]]; then
                    scale="${DEFAULT_SCALE}"
                else
                    scale="$3"
                fi

                calculate_sine "${angle}" "${scale}"
                exit 0
                ;;
            --cos)
                # Cosine function requires at least an angle argument
                if [[ "$#" -lt 2 ]]; then
                    display_error "Cosine requires an angle argument"
                    display_usage
                    exit 1
                fi

                angle="$2"
                if [[ "$3" == "" ]]; then
                    scale="${DEFAULT_SCALE}"
                else
                    scale="$3"
                fi

                calculate_cosine "${angle}" "${scale}"
                exit 0
                ;;
            --tan)
                # Tangent function requires at least an angle argument
                if [[ "$#" -lt 2 ]]; then
                    display_error "Tangent requires an angle argument"
                    display_usage
                    exit 1
                fi

                angle="$2"
                if [[ "$3" == "" ]]; then
                    scale="${DEFAULT_SCALE}"
                else
                    scale="$3"
                fi

                calculate_tangent "${angle}" "${scale}"
                exit 0
                ;;
            --compound)
                # Compound interest requires principal, rate, and years
                if [[ "$#" -lt 4 ]]; then
                    display_error "Compound interest requires principal, rate, years, and scale arguments"
                    display_usage
                    exit 1
                fi

                principal="$2"
                rate="$3"
                years="$4"
                if [[ "$5" == "" ]]; then
                    scale="${DEFAULT_SCALE}"
                else
                    scale="$5"
                fi

                calculate_compound_interest "${principal}" "${rate}" "${years}" "${scale}"
                exit 0
                ;;
            --sqrt)
                # Square root requires a number argument
                if [[ "$#" -lt 2 ]]; then
                    display_error "Square root requires a number argument"
                    display_usage
                    exit 1
                fi

                number="$2"
                if [[ "$3" == "" ]]; then
                    scale="${DEFAULT_SCALE}"
                else
                    scale="$3"
                fi

                # Note: Fixed bug - was passing ${number} twice
                calculate_square_root "${number}" "${scale}"
                exit 0
                ;;
            *)
                # Unknown feature flag
                display_error "Unknown feature: ${feature}"
                display_usage
                exit 1
                ;;
        esac
    fi

    # Standard mode: basic arithmetic operations
    # Require at least 3 arguments: num1 operator num2
    if [[ "$#" -lt 3 ]]; then
        display_error "Not enough arguments"
        display_usage
        exit 1
    fi

    # Reject more than 4 arguments
    if [[ "$#" -gt 4 ]]; then
        display_error "Too many arguments"
        printf "\nInvalid usage. This script accepts: num1 operator num2 [precision]\n"
        display_usage
        exit 1
    fi

    # Parse positional arguments
    num="$1"
    operator="$2"
    num2="$3"

    # Use default scale if precision not provided
    if [[ "$4" == "" ]]; then
        scale="${DEFAULT_SCALE}"
    else
        scale="$4"
    fi

    # Validate first operand is a number
    if ! is_number "${num}"; then
        display_error "First argument must be a number"
        display_usage
        exit 1
    fi

    # Validate operator is supported
    if ! validate_operator "${operator}"; then
        display_error "Operator must be one of: + - * /"
        exit 1
    fi

    # Validate second operand is a number
    if ! is_number "${num2}"; then
        display_error "Third argument must be a number"
        exit 1
    fi

    # Validate precision is a valid non-negative integer
    if ! validate_precision "${scale}"; then
        display_error "Precision must be a non-negative integer"
        exit 1
    fi

    # Guard against division by zero
    if [[ "${operator}" == "/" && "${num2}" == "0" ]]; then
        display_error "Division by zero is not allowed"
        exit 1
    fi

    # Perform the calculation and display results
    perform_basic_operation "${num}" "${operator}" "${num2}" "${scale}"
    exit 0
}

# Script entry point - pass all command-line arguments to main function
main "$@"
