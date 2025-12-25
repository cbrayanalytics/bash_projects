#!/usr/bin/env bash

#######################
# Helper functions
#######################

# Print usage information and available conversion types.
display_usage() {
  cat <<EOF
Usage: ./case_converter.sh <conversion_type> <text>

Conversion types:
upper    - Convert all to uppercase
lower    - Convert all to lowercase
title    - First letter uppercase, rest lowercase
toggle   - First letter lowercase, rest Uppercase
proper   - Each word capitalized (BONUS)

You may provide text directly or as a file with option: -f <filename>

EOF
}

######################
# Logging functions
######################

# Print a formatted error message to stdout (caller decides about stderr).
display_error() {
  local message="$1"
  printf "✗ Error: %s\n" "${message}"
}

######################
# Validation functions
######################

# Ensure the script is called with at least 2 arguments.
# Arguments:
#   $1 - number of arguments to validate (typically "$#").
validate_arguments() {
  local arg_count="$1"

  if [[ "${arg_count}" -lt 2 ]]; then
    local err_msg="At least 2 arguments required"
    display_error "${err_msg}"
    display_usage
    exit 1
  fi
}

# Validate that the requested conversion type is one of the supported ones.
# Arguments:
#   $1 - conversion type (upper|lower|title|toggle|proper).
validate_conversion_type() {
  local valid_types=("upper" "lower" "title" "toggle" "proper")
  local type="$1"
  local not_found=1

  # Linear search through valid_types.
  for value in "${valid_types[@]}"; do
    if [[ ${type} == "${value}" ]]; then
      not_found=0
      break
    fi
  done

  if ((not_found)); then
    local err_msg="Invalid conversion type: ${type}"
    display_error "${err_msg}"
    display_usage
    exit 1
  fi
}

######################
# Conversion functions
######################

# Convert all characters to uppercase.
# Arguments:
#   $1 - input text.
convert_to_upper() {
  local text="$1"
  echo "${text^^}"
}

# Convert all characters to lowercase.
# Arguments:
#   $1 - input text.
convert_to_lower() {
  local text="$1"
  echo "${text,,}"
}

# Convert to "title" case: first character uppercase, rest lowercase.
# (Single word / first character only, as implemented.)
# Arguments:
#   $1 - input text.
convert_to_title() {
  local text="$1"
  local lowered="${text,,}"
  echo "${lowered^}"
}

# Toggle case: first character lowercase, rest uppercase.
# Arguments:
#   $1 - input text.
convert_to_toggle() {
  local text="$1"
  local upped="${text^^}"
  echo "${upped,}"
}

# Bonus: Proper case for each word (capitalize each word).
# Splits on IFS whitespace, capitalizes each word, then rejoins with spaces.
# Arguments:
#   $1 - input text.
convert_to_proper() {
  local words=($1)
  local output=""

  for word in "${words[@]}"; do
    local lowered="${word,,}"
    local proper_word="${lowered^}"
    output+="${proper_word} "
  done

  # Trim trailing space.
  output="${output% }"
  echo "${output}"
}

# Dispatch to the correct conversion function based on type.
# Arguments:
#   $1 - conversion type.
#   $2 - input text.
perform_conversion() {
  local type="$1"
  local text="$2"

  case "${type}" in
  upper)
    convert_to_upper "${text}"
    ;;
  lower)
    convert_to_lower "${text}"
    ;;
  title)
    convert_to_title "${text}"
    ;;
  toggle)
    convert_to_toggle "${text}"
    ;;
  proper)
    convert_to_proper "${text}"
    ;;
  *)
    local err_msg="Unknown conversion type"
    display_error "${err_msg}"
    exit 1
    ;;
  esac
}

######################
# File function
######################

# Read the contents of a file into stdout.
# Arguments:
#   $1 - path to file.
read_from_file() {
  local file="$1"

  # Ensure file exists and is a regular file.
  if ! [[ -f "${file}" ]]; then
    local err_msg="File not found or unreadable: ${file}"
    display_error "${err_msg}"
    exit 1
  fi

  # Use bash builtin to read file content.
  local text
  text=$(<"$file")
  echo "${text}"
}

######################
# Main function
######################

# Main entry point: parse arguments, validate, perform conversion, print result.
main() {
  # If second arg is "-f" and third arg is provided, treat it as filename.
  if [[ "$2" == "-f" && -n "$3" ]]; then
    text="$(read_from_file "$3")"

    # Naive error detection: if read_from_file printed a message containing "Error".
    # (You may prefer to check exit status instead.)
    if [[ "${text}" =~ "Error" ]]; then
      printf "%s\n" "${text}"
      exit 1
    fi

    type="$1"
  else
    # Otherwise treat second arg as direct text.
    type="$1"
    text="$2"
  fi

  # Validate overall arguments and specific conversion type.
  validate_arguments "$#"
  validate_conversion_type "${type}"

  # Perform the requested conversion.
  converted="$(perform_conversion "${type}" "${text}")"

  # Display original and converted text.
  printf "Original: %s\n" "${text}"
  printf "Converted: %s\n" "${converted}"

  exit 0
}

# Invoke main with all command-line arguments.
main "$@"
