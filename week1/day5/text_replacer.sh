#!/usr/bin/env bash

################################################################################
# Script Name: text_replacer.sh
# Description: Text transformation utility that demonstrates multiple
#              pattern-based replacement and cleanup operations on strings.
# Author: Casey Bray
# Version: 1.0
# Usage: See display_usage() for details.
################################################################################

#######################
# Helper functions
#######################

# Display usage information and available modes.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   None
# OUTPUTS:
#   Writes usage information to STDOUT.
# RETURNS:
#   None
display_usage() {
  cat <<EOF
Usage: ./text_replacer.sh <pattern> <replacement> <text>
Bonus: ./text_replacer.sh -c <pattern> <replacement> <text>

Flags:
  -c   Enable custom replacement mode (only run custom_replace).
  -i   Case-insensitive matching (used only with -c).

Examples:
  ./text_replacer.sh "hello" "hi" "hello world hello universe"
  ./text_replacer.sh -c -i "foo" "bar" "foo FOO bar"
EOF
}

#######################
# Logging functions
#######################

# Print a formatted error message to STDERR.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Error message string to display.
# OUTPUTS:
#   Writes formatted error message to STDERR.
# RETURNS:
#   None
display_error() {
  local err_msg="$1"
  printf "✗ Error: %s\n" "${err_msg}" >&2
}

#######################
# Validation functions
#######################

# Validate that the script received the minimum required arguments.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Argument count (typically $#).
# OUTPUTS:
#   Writes error and usage information if validation fails.
# RETURNS:
#   None
validate_arguments() {
  local argc="$1"

  if [[ "${argc}" -lt 1 ]]; then
    local err_msg="At least one argument required."
    display_error "${err_msg}"
    display_usage
  fi
}

######################
# Conversion functions
######################

# Replace the first occurrence of a specific pattern within text.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text to search.
#   $2 - Pattern to search for.
#   $3 - Replacement string.
# OUTPUTS:
#   Writes modified text (first match replaced) to STDOUT.
# RETURNS:
#   None
replace_first_occurence() {
  local text="$1"
  local pattern="$2"
  local replacement="$3"

  local final="${text/${pattern}/${replacement}}"
  echo "${final}"
}

# Replace all occurrences of a specific pattern within text.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text to search.
#   $2 - Pattern to search for.
#   $3 - Replacement string.
# OUTPUTS:
#   Writes modified text (all matches replaced) to STDOUT.
# RETURNS:
#   None
replace_all_occurences() {
  local text="$1"
  local pattern="$2"
  local replacement="$3"

  local final="${text//${pattern}/${replacement}}"
  echo "${final}"
}

# Remove all spaces from the input text.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text.
# OUTPUTS:
#   Writes text with all space characters removed to STDOUT.
# RETURNS:
#   None
remove_all_spaces() {
  local text="$1"

  local final="${text// /}"
  echo "${final}"
}

# Replace all spaces with hyphens in the input text.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text.
# OUTPUTS:
#   Writes text with spaces replaced by hyphens to STDOUT.
# RETURNS:
#   None
replace_space_with_dash() {
  local text="$1"

  local final="${text// /-}"
  echo "${final}"
}

# Collapse multiple consecutive spaces into a single space.
# Uses an iterative approach to handle runs of any length.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text.
# OUTPUTS:
#   Writes text with consecutive spaces collapsed to a single space to STDOUT.
# RETURNS:
#   None
collapse_multiple_spaces() {
  local text="$1"
  local result="$text"

  # Repeatedly replace double spaces with a single space until none remain.
  while [[ "${result}" == *"  "* ]]; do
    result="${result//  / }"
  done

  echo "${result}"
}

# Remove all numeric digits (0-9) from the input text.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text.
# OUTPUTS:
#   Writes text with all digits removed to STDOUT.
# RETURNS:
#   None
remove_all_numbers() {
  local text="$1"
  local result="${text}"
  local digits=(0 1 2 3 4 5 6 7 8 9)

  # Iterate through each digit and remove all occurrences.
  for digit in "${digits[@]}"; do
    result="${result//${digit}/}"
  done

  echo "${result}"
}

# Replace all underscores with hyphens in the input text.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text.
# OUTPUTS:
#   Writes text with underscores replaced by hyphens to STDOUT.
# RETURNS:
#   None
replace_underscores_with_hyphens() {
  local text="$1"
  local result="${text//_/-}"
  echo "${result}"
}

# Remove file extension from the input text (everything after last dot).
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text (typically a filename).
# OUTPUTS:
#   Writes text with extension removed to STDOUT.
# RETURNS:
#   0 if an extension was found and removed.
#   1 if no extension was found (input echoed unchanged).
remove_extension() {
  local text="$1"

  # Check if text contains a period.
  if [[ "${text}" =~ \. ]]; then
    local result="${text%.*}"
    echo "${result}"
    return 0
  else
    echo "${text}"
    return 1
  fi
}

# Perform custom pattern replacement with optional case-insensitive mode.
# Uses sed for case-insensitive matching, native Bash otherwise.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   $1 - Input text.
#   $2 - Pattern to search for.
#   $3 - Replacement string.
#   $4 - Case-insensitive flag (true/false).
# OUTPUTS:
#   Writes modified text to STDOUT.
# RETURNS:
#   None
custom_replace() {
  local text="$1"
  local pattern="$2"
  local replacement="$3"
  local case_flag="$4"

  if "${case_flag}"; then
    # Use sed for case-insensitive global replacement.
    local result=""
    result="$(echo "${text}" | sed "s/${pattern}/${replacement}/gi")"
    echo "${result}"
  else
    # Use native Bash parameter expansion for case-sensitive replacement.
    local result="${text//${pattern}/${replacement}}"
    echo "${result}"
  fi
}

#######################
# Main function
#######################

# Main entry point for the script.
# Handles flag parsing and dispatches to custom mode or demo transformations.
#
# GLOBALS:
#   None
# ARGUMENTS:
#   All command-line arguments passed to the script.
# OUTPUTS:
#   Prints original text and each transformation result to STDOUT.
# RETURNS:
#   Exit status of the called operation (0 on success, non-zero on error).
main() {
  custom_mode=false
  case_insensitive=false

  # Validate at least one argument is present.
  validate_arguments "$#"

  # Parse leading flags (e.g., -c, -i).
  while [[ "$1" == "-"* ]]; do
    if [[ "$1" == "-c" ]]; then
      custom_mode=true
      shift
    elif [[ "$1" == "-i" ]]; then
      case_insensitive=true
      shift
    else
      err_msg="Unknown flag: $1"
      display_error "${err_msg}"
      display_usage
      exit 1
    fi
  done

  # Custom mode: only run a single replacement using the given pattern/text.
  if "${custom_mode}"; then
    args="$#"
    if [[ "${args}" -lt 3 ]]; then
      err_msg="Custom mode requires <pattern> <replacement> <text>"
      display_error "${err_msg}"
      display_usage
      exit 1
    fi

    pattern="$1"
    replacement="$2"
    text="$3"

    printf "Original text:    %s\n" "${text}"
    result=$(custom_replace "${text}" "${pattern}" "${replacement}" "${case_insensitive}")
    printf "Result:           %s\n" "${result}"
  fi

  # Demo mode: run all built-in transformations using the same pattern/text.
  pattern="$1"
  replacement="$2"
  text="$3"

  printf "Original text:            %s\n\n" "${text}"

  res1="$(replace_first_occurence "${text}" "${pattern}" "${replacement}")"
  printf "Replace first '%s':    %s\n" "${pattern}" "${res1}"

  res2="$(replace_all_occurences "${text}" "${pattern}" "${replacement}")"
  printf "Replace all '%s':      %s\n" "${pattern}" "${res2}"

  res3="$(remove_all_spaces "${text}")"
  printf "Remove spaces:            %s\n" "${res3}"

  res4="$(replace_space_with_dash "${text}")"
  printf "Replace spaces w/ dash:   %s\n" "${res4}"

  res5="$(collapse_multiple_spaces "${text}")"
  printf "Collapse multi-spaces:    %s\n" "${res5}"

  res6="$(remove_all_numbers "${text}")"
  printf "Remove numbers:           %s\n" "${res6}"

  res7="$(replace_underscores_with_hyphens "${text}")"
  printf "Underscores to hyphens:   %s\n" "${res7}"

  # Only attempt to remove an extension if there's at least one dot.
  if [[ "${text}" =~ . ]]; then
    res8="$(remove_extension "${text}")"
    printf "Remove extension          %s\n" "${res8}"
  fi

  exit 0
}

# Execute main function with all script arguments.
main "$@"
