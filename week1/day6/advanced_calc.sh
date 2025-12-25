#!/usr/bin/env bash

## ========================================
## FUNCTIONS
## ========================================

# display_usage
# Print script usage and examples to standard output.
display_usage() {
    cat <<EOF

Usage:
  ./advanced_calc.sh mod <number1> <number2>
  ./advanced_calc.sh exp <base> <exponent>
  ./advanced_calc.sh fact <number>        (bonus)
  ./advanced_calc.sh sqrt <number>        (bonus)

Examples:
  ./advanced_calc.sh mod 17 5
  ./advanced_calc.sh exp 2 8
  ./advanced_calc.sh fact 5
  ./advanced_calc.sh sqrt 9
EOF
}

# display_error
# Print a formatted error message to standard output (or stderr if preferred).
display_error() {
    printf "\n✗ Error: %s\n" "$1"
}

# is_integer
# Return success if the provided value is an integer (optional leading minus).
# Uses a POSIX character class to match digits.
is_integer() {
    local value="$1"
    if [[ "$value" =~ ^-?[0-9]+$ ]]; then
        return 0
    else
        return 1
    fi
}

# validate_basic_args
# Validate the number of arguments provided to the script.
# Exit with an error message and usage information if the number of arguments is insufficient.
validate_basic_args() {
    local argc="$#"
    if [[ "$argc" -lt 3 ]]; then
        display_error "Not enough arguments"
        display_usage
        exit 1
    fi
}

# validate_numbers
# Validate that the provided numbers are integers.
# Exit with an error message if either number is not an integer.
validate_numbers() {
    local num1="$1"
    local num2="$2"
    if ! is_integer "${num1}"; then
        display_error "First number must be an integer"
        exit 1
    fi
    if ! is_integer "${num2}"; then
        display_error "Second number must be an integer"
        exit 1
    fi
}

# perform_modulo
# Perform modulo operation on two integers.
# Exit with an error message if the second number is zero.
perform_modulo() {
    local a="$1"
    local b="$2"

    ## Check if
    if [[ "${b}" -eq 0 ]]; then
        display_error "Modulo by zero is not allowed"
        exit 1
    fi

    local result=$((a % b))

    cat <<EOF
Modulo Operation  ${a} % ${b}
Result: ${result}

Explanation: ${a} ÷ ${b} = ${a} / ${b} remainder ${result}
(${b} × (${a} / ${b}) = (${b} * (${a} / ${b})), and ${a} - (${b} * (${a} / ${b})) = ${result})
EOF

    if [[ "${result}" -eq 0 ]]; then
        printf "Use case: %s is divisible by %s (remainder is 0)\n" "${a}" "${b}"
    else
        printf "Use case: Check if %s is divisible by %s? No (remainder is not 0)\n" "${a}" "${b}"
    fi
}

# perform_exponentiation
# Perform exponentiation operation on two integers.
# Exit with an error message if the exponent is negative.
perform_exponentiation() {
    local base="$1"
    local exponent="$2"

    if [[ "${exponent}" -lt 0 ]]; then
        display_error "Negative exponents not supported in this simple script"
        exit 1
    fi

    local result=$((base ** exponent))

    cat <<EOF
Exponentiation: ${base} ^ ${exponent}
Result: ${result}

Calculation steps:
EOF

    local running_value=1
    local current_power=0

    while [[ "${current_power}" -lt "${exponent}" ]]; do
        current_power=$((current_power + 1))
        running_value=$((running_value * base))
        cat <<EOF
${base} ^ ${current_power} = ${running_value}
EOF
    done

    cat <<EOF

Use case: Exponentiation models repeated multiplication.
For example, compound growth, powers of 2, or combinations of bits.
EOF
}

# perform_factorial
# Perform factorial operation on an integer.
# Exit with an error message if the number is negative.
perform_factorial() {
    local n="$1"

    if [[ "${n}" -lt 0 ]]; then
        display_error "Factorial is not defined for negative numbers"
        exit 1
    fi

    local result=1
    local i=1

    cat <<EOF
Factorial: ${n}!

EOF

    while [[ ${i} -le n ]]; do
        result=$((result * i))
        cat <<EOF
Step ${i} : partial result = ${result}
EOF
        i=$((i + 1))
    done

    cat <<EOF

Result: ${n}! = ${result}
Use case: Factorial is used in permutations, combinations, and probability.
EOF
}

# perform_sqrt
# Perform square root operation on a non-negative integer.
# Exit with an error message if the number is negative.
perform_sqrt() {
    local n="$1"

    if [[ "${n}" -lt 0 ]]; then
        display_error "Square root of negative numbers not supported (no complex numbers)"
        exit 1
    fi

    local sqrt_value=$(echo "scale=4; sqrt(${n})" | bc)

    cat <<EOF
Square root operation: √ ${n}
Result (approx): ${sqrt_value}

Use case: Distances, geometry, and standard deviation often use square roots.
EOF
}

## ========================================
## MAIN EXECUTION
## ========================================

main() {
    ## Step 1: Ensure at least operation + 2 args (for mod/exp).
    ## Note: factorial and sqrt can later relax this.
    if [[ "$#" -eq 0 ]]; then
        display_error "No operation provided"
        display_usage
        exit 1
    fi

    operation="$1"

    ## Handle factorial and sqrt separately (bonus)
    if [[ "${operation}" == "fact" ]]; then
        if [[ "$#" -ne 2 ]]; then
            display_error "Usage: ./advanced_calc fact <number>"
            exit 1
        fi

        number="$2"

        if ! is_integer "${number}"; then
            display_error "Argument must be an integer"
            exit 1
        fi
        perform_factorial "${number}"
        exit 0
    fi

    ## Handle square root separately (only needs 1 number - bonus)
    if [[ "${operation}" == "sqrt" ]]; then
        if [[ "$#" -ne 2 ]]; then
            display_error "Usage: ./advanced_calc sqrt <number>"
            exit 1
        fi

        number="$2"

        if ! is_integer "${number}"; then
            display_error "Argument must be an integer"
            exit 1
        fi
        perform_sqrt "${number}"
        exit 0
    fi

    ## For mod and exp, need 3 arguments total
    validate_basic_args "$@"

    num1="$2"
    num2="$3"

    ## Validate both numbers are integers
    validate_numbers "${num1}" "${num2}"

    ## Perform the requested operation
    case "${operation}" in
    mod)
        perform_modulo "${num1}" "${num2}"
        ;;
    exp)
        perform_exponentiation "${num1}" "${num2}"
        ;;
    *)
        display_error "Unknown operation: ${operation}"
        display_usage
        exit 1
        ;;
    esac

    exit 0
}

main "$@"
