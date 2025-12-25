#!/usr/bin/env bash

## ========================================
## FUNCTIONS
## ========================================

# display_usage
# Print script usage and examples to standard output.
display_usage() {
  cat <<EOF
Usage:
  ./calc.sh <number1> <operator> <number2>
  ./calc.sh <expression parts...>
  ./calc.sh '<expression>'

Examples:
  ./calc.sh 10 + 5
  ./calc.sh 20 / 4
  ./calc.sh 10 + 5 - 3 '*' 2
  ./calc.sh '(10 + 5) * 2'           # Quote complex expressions
  ./calc.sh '(10 + 4) / 2'           # Parentheses for grouping

Note: Use quotes or escape special characters like * and ()
EOF
}

# display_error
# Print a formatted error message to standard output (or stderr if preferred).
display_error() {
  local message="$1"
  printf "✗ Error: %s\n" "${message}"
}

# is_integer
# Return success if the provided value is an integer (optional leading minus).
# Uses a POSIX character class to match digits.
is_integer() {
  local value="$1"
  local pattern='^-?[[:digit:]]+$'

  if [[ "${value}" =~ ${pattern} ]]; then
    return 0
  else
    return 1
  fi
}

# validate_tokens
# Ensure each token is either:
#   - a valid operator/parenthesis: + - * / ( )
#   - a valid integer (checked via is_integer)
# Exit the script if any invalid token is found.
validate_tokens() {
  local tokens_array=("$@")
  local tokens_allowed='^[+*/()-]$'

  for token in "${tokens_array[@]}"; do
    if [[ ${token} =~ ${tokens_allowed} ]]; then
      # Valid operator/parenthesis token
      continue
    elif is_integer "${token}"; then
      # Valid integer operand
      continue
    else
      # Any other token is considered invalid
      display_error "Invalid token in expression: ${token}"
      exit 1
    fi
  done
}

# contains_division_by_zero
# Scan the token list for the pattern "/ 0".
# Returns:
#   0 (success) if a division-by-zero pattern is found
#   1 (failure) if no such pattern exists
contains_division_by_zero() {
  local tokens_array=("$@")
  local i=0

  # Iterate up to the second-to-last element to safely look ahead by one.
  while ((i < ${#tokens_array[@]} - 1)); do
    local current="${tokens_array[i]}"
    local next="${tokens_array[$((i + 1))]}"

    if [[ "${current}" == "/" && "${next}" == 0 ]]; then
      return 0
    fi
    ((i++))
  done
  return 1
}

# build_expression_string
# Reconstruct the arithmetic expression as a single string with spaces
# between tokens. This is what will be evaluated by the arithmetic engine.
build_expression_string() {
  local tokens_array=("$@")
  local expr

  for token in "${tokens_array[@]}"; do
    if [[ -z ${expr} ]]; then
      expr="${token}"
    else
      expr="${expr} ${token}"
    fi
  done
  echo "${expr}"
}

# evaluate_expression
# Evaluate the provided expression using Bash arithmetic expansion.
# Assumes tokens have already been validated.
# On success, prints the numeric result and returns 0.
# On failure (empty or invalid expression), prints an error and returns 1.
evaluate_expression() {
  local expr="$1"
  local result

  # Guard against an empty expression
  if [[ -z "$expr" ]]; then
    display_error "Empty expression"
    return 1
  fi

  # Attempt arithmetic evaluation; suppress runtime errors from the shell.
  if ! result=$((expr)) 2>/dev/null; then
    display_error "Invalid expression"
    return 1
  fi

  # Return result via standard output
  echo "$result"
  return 0
}

# normalize_expression
# Add spaces around operators and parentheses so that an expression provided
# as a single string (e.g. '(10+2)*(4+8)') can be safely tokenized.
# Also collapses multiple spaces into a single space.
normalize_expression() {
  local expr="$1"

  # Add spaces around special characters to separate them into tokens.
  expr="${expr//\(/ ( }"
  expr="${expr//\)/ ) }"
  expr="${expr//+/ + }"
  expr="${expr//-/ - }"
  expr="${expr//\*/ * }"
  expr="${expr//\// / }"

  # Collapse repeated spaces into a single space.
  echo "$expr" | tr -s ' '
}

## ========================================
## MAIN
## ========================================

main() {

  # If a single argument is provided, treat it as a full expression string.
  # Normalize it and split into tokens without triggering glob expansion.
  if [[ "$#" -eq 1 ]]; then
    normalized=$(normalize_expression "$1")
    IFS=' ' read -ra tokens <<<"$normalized"
    set -- "${tokens[@]}"
  fi

  # Require at least three tokens (e.g., "number op number") after normalization.
  if [[ "$#" -lt 3 ]]; then
    display_error "Not enough arguments"
    display_usage
    exit 1
  fi

  # Step 2: Capture the normalized and possibly expanded arguments
  # as an ordered list of tokens (numbers, operators, parentheses).
  tokens_array=("$@")

  # Step 3: Syntactic validation of tokens.
  # Ensures every token is either a supported operator/parenthesis
  # or a valid integer; terminates on the first invalid token.
  validate_tokens "${tokens_array[@]}"

  # Step 4: Semantic safety check for division-by-zero patterns.
  # Scans the token stream for "/ 0" and aborts evaluation if found.
  if contains_division_by_zero "${tokens_array[@]}"; then
    display_error "Division by zero is not allowed"
    exit 1
  fi

  # Step 5: Reconstruct a single arithmetic expression string
  # from the validated token list for use with arithmetic expansion.
  expr=$(build_expression_string "${tokens_array[@]}")

  # Step 6: Evaluate the expression using Bash's arithmetic engine.
  # On failure, evaluate_expression emits an error and returns non‑zero.
  result=$(evaluate_expression "${expr}")

  # Step 7: Present the final, evaluated result to the user in a
  # readable "<expression> = <value>" format, then exit successfully.
  printf "%s = %s ✅\n" "${expr}" "${result}"
  exit 0
}

# Entrypoint: delegate all command‑line arguments to main for processing.
main "$@"
