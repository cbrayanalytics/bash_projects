#!/usr/bin/env bash
#
# File List Manager
#
# Description: A comprehensive bash script for managing, sorting, filtering,
#              and analyzing arrays of filenames.
# Author: [Your Name]
# Created: [Date]
# Usage: ./file_list.sh [filename1] [filename2] ...
#
# Exit Codes:
#   0 - Success
#   1 - Error

set -euo pipefail  # Exit on error, undefined variable, or pipe failure
IFS=$'\n\t'        # Set Internal Field Separator for safer word splitting

## ========================================
## GLOBAL VARIABLES
## ========================================

declare -a files  # Main file array (currently unused - consider removing)

## ========================================
## HELPER FUNCTIONS
## ========================================

# Display script usage information to stdout
#
# Arguments:
#   None
# Outputs:
#   Usage documentation to stdout
display_usage() {
  cat <<EOF

Usage: ./file_list.sh [filename1] [filename2] ...

If no arguments provided, uses default file list.

Examples:
  ./file_list.sh
  ./file_list.sh document.txt report.pdf image.png

EOF
}

# Display error message to stderr
#
# Arguments:
#   $1 - Error message string
# Outputs:
#   Formatted error message to stderr
display_error() {
  local msg="$1"
  printf "✗ Error: %s\n" "${msg}" >&2
}

## ========================================
## ARRAY DISPLAY FUNCTIONS
## ========================================

# Display formatted list of files with indices
#
# Arguments:
#   $1 - Nameref to file array
#   $2 - Header message string
# Outputs:
#   Formatted file list to stdout
display_file_list() {
  local -n file_array_ref="$1"
  local msg="$2"

  printf "\n%s\n" "${msg}"
  printf "%s\n" "---------"

  for index in "${!file_array_ref[@]}"; do
    printf "[%s] %s\n" "${index}" "${file_array_ref[${index}]}"
  done

  printf "\n"
}

# Display total count of files in array
#
# Arguments:
#   $1 - Nameref to file array
# Outputs:
#   File count to stdout
display_file_count() {
  local -n file_array_ref="$1"

  printf "\nTotal files: %s\n" "${#file_array_ref[@]}"
}

# Display first and last files in array
#
# Arguments:
#   $1 - Nameref to file array
# Outputs:
#   First and last filenames to stdout
display_first_and_last() {
  local -n file_array_ref="$1"
  local first="${file_array_ref[0]}"
  local last="${file_array_ref[-1]}"

  printf "\nFirst file: %s\n" "${first}"
  printf "Last file: %s\n" "${last}"
  printf "\n"
}

# Display character length of each filename
#
# Arguments:
#   $1 - Nameref to file array
# Outputs:
#   Filename and character count for each file to stdout
display_file_lengths() {
  local -n file_array_ref="$1"

  printf "\n%s\n" "File lengths:"
  printf "%s\n" "-------------"

  for file in "${file_array_ref[@]}"; do
    printf "%s - %s characters\n" "${file}" "${#file}"
  done

  printf "\n"
}

## ========================================
## ARRAY MODIFICATION FUNCTIONS
## ========================================

# Add a new file to the array
#
# Arguments:
#   $1 - Nameref to file array
#   $2 - Filename to add
# Outputs:
#   Confirmation message to stdout
add_file_to_array() {
  local -n file_array_ref="$1"
  local new_filename="$2"

  printf "\nAdding new file: %s\n" "${new_filename}"

  file_array_ref+=("${new_filename}")

  printf "Updated total: %s files\n" "${#file_array_ref[@]}"
}

# Remove a file from the array
#
# Arguments:
#   $1 - Nameref to file array
#   $2 - Filename to remove
# Returns:
#   0 if file removed, 1 if not found
# Outputs:
#   Status message to stdout
remove_file_from_array() {
  local -n files_array_ref="$1"
  local file_to_remove="$2"
  local -a new_array=()
  local found=false

  for file in "${files_array_ref[@]}"; do
    if [[ "${file}" == "${file_to_remove}" ]]; then
      found=true
      continue
    fi
    new_array+=("${file}")
  done

  if [[ "${found}" == "true" ]]; then
    files_array_ref=("${new_array[@]}")
    printf "Removed: %s\n" "${file_to_remove}"
    return 0
  else
    printf "File not found: %s\n" "${file_to_remove}" >&2
    return 1
  fi
}

## ========================================
## ARRAY PROCESSING FUNCTIONS
## ========================================

# Sort array alphabetically into new array
#
# Arguments:
#   $1 - Nameref to source file array
#   $2 - Nameref to destination sorted array
# Outputs:
#   Status message to stdout
sort_array_alphabetically() {
  local -n file_array_ref="$1"
  local -n sorted_array_ref="$2"

  printf "\n%s\n" "Sorting files alphabetically..."
  printf "\n"

  mapfile -t sorted_array_ref < <(printf '%s\n' "${file_array_ref[@]}" | sort)
}

# Filter files by extension and output matching filenames
#
# Arguments:
#   $1 - Nameref to file array
#   $2 - Extension to filter (without dot)
#   $3 - Optional: "true" to show verbose output
# Outputs:
#   Matching filenames to stdout (one per line)
filter_by_extension() {
  local -n file_array_ref="$1"
  local extension="$2"
  local verbose="${3:-false}"
  local -a filtered_array=()

  # Display header if verbose mode enabled
  if [[ "${verbose}" == "true" ]]; then
    printf "\n%s %s\n" "Filtering files by extension:" "${extension}"
    printf "%s\n" "-----------------------------------"
  fi

  # Build filtered array
  for filename in "${file_array_ref[@]}"; do
    if [[ "${filename}" =~ \. ]]; then
      local file_extension="${filename##*.}"
      if [[ "${file_extension}" == "${extension}" ]]; then
        filtered_array+=("${filename}")
      fi
    fi
  done

  # Output results
  if [[ "${#filtered_array[@]}" -eq 0 ]]; then
    [[ "${verbose}" == "true" ]] && printf "No files found with extension: %s\n" "${extension}" >&2
  else
    printf "%s\n" "${filtered_array[@]}"
  fi
}

# Extract unique file extensions from array
#
# Arguments:
#   $1 - Nameref to source file array
#   $2 - Nameref to destination extensions array
# Note:
#   Populates the extensions array passed by reference
get_unique_extensions() {
  local -n array_ref="$1"
  local -n extensions_ref="$2"

  # Clear destination array
  extensions_ref=()

  for filename in "${array_ref[@]}"; do
    # Check if filename contains a dot
    if [[ "${filename}" =~ \. ]]; then
      local extension="${filename##*.}"

      # Check if extension already in array (proper membership test)
      local found=false
      for existing in "${extensions_ref[@]}"; do
        if [[ "${existing}" == "${extension}" ]]; then
          found=true
          break
        fi
      done

      # Add if not found
      [[ "${found}" == "false" ]] && extensions_ref+=("${extension}")
    fi
  done
}

## ========================================
## SEARCH AND ANALYSIS FUNCTIONS
## ========================================

# Search for files matching a pattern
#
# Arguments:
#   $1 - Nameref to file array to search
#   $2 - Nameref to results array
#   $3 - Search term (substring match)
# Outputs:
#   Matching files to stdout
search_files() {
  local -n files_array_ref="$1"
  local -n matches_ref="$2"
  local search_term="$3"

  printf "\n%s %s\n" "Searching for:" "${search_term}"
  printf "%s\n" "------------------------"

  for file in "${files_array_ref[@]}"; do
    if [[ "${file}" == *"${search_term}"* ]]; then
      matches_ref+=("${file}")
      printf "  ✓ %s\n" "${file}"
    fi
  done

  if [[ "${#matches_ref[@]}" -eq 0 ]]; then
    printf "No matches found.\n"
  fi

  printf "\n"
}

# Find longest filename in array
#
# Arguments:
#   $1 - Nameref to file array
# Outputs:
#   "filename length" to stdout
find_longest_filename() {
  local -n array_ref="$1"
  local longest=""
  local max_length=0

  # Handle empty array
  if [[ "${#array_ref[@]}" -eq 0 ]]; then
    printf "No-File 0"
    return
  fi

  # Find longest
  for filename in "${array_ref[@]}"; do
    if [[ "${#filename}" -gt "${max_length}" ]]; then
      max_length="${#filename}"
      longest="${filename}"
    fi
  done

  printf "%s %s" "${longest}" "${max_length}"
}

# Find shortest filename in array
#
# Arguments:
#   $1 - Nameref to file array
# Outputs:
#   "filename length" to stdout
find_shortest_filename() {
  local -n array_ref="$1"

  # Handle empty array
  if [[ "${#array_ref[@]}" -eq 0 ]]; then
    printf "No-File 0"
    return
  fi

  local shortest="${array_ref[0]}"
  local min_length="${#shortest}"

  # Find shortest
  for filename in "${array_ref[@]}"; do
    if [[ "${#filename}" -lt "${min_length}" ]]; then
      min_length="${#filename}"
      shortest="${filename}"
    fi
  done

  printf "%s %s" "${shortest}" "${min_length}"
}

# Display longest and shortest filename statistics
#
# Arguments:
#   $1 - Nameref to file array
# Outputs:
#   Formatted statistics to stdout
display_longest_and_shortest() {
  local -n file_array_ref="$1"
  local longest longest_len shortest shortest_len

  printf "\n%s\n" "Filename Statistics:"
  printf "%s\n" "--------------------"

  read -r shortest shortest_len <<<"$(find_shortest_filename file_array_ref)"
  read -r longest longest_len <<<"$(find_longest_filename file_array_ref)"

  printf "Shortest: %s (%s characters)\n" "${shortest}" "${shortest_len}"
  printf "Longest: %s (%s characters)\n" "${longest}" "${longest_len}"
  printf "\n"
}

# Display files grouped by their extensions
#
# Arguments:
#   $1 - Nameref to file array
# Outputs:
#   Formatted file listing grouped by extension to stdout
display_files_by_extension() {
  local -n files_array_ref="$1"
  local -a unique_extensions=()  # FIX: Declare local array

  # Get unique extensions
  get_unique_extensions files_array_ref unique_extensions

  printf "\n%s\n" "Files Grouped by Extension:"
  printf "%s\n" "----------------------------"

  for ext in "${unique_extensions[@]}"; do
    printf ".%s files:\n" "${ext}"

    local -a filtered=()
    mapfile -t filtered < <(filter_by_extension files_array_ref "${ext}" "false")

    for file in "${filtered[@]}"; do
      printf "  - %s\n" "${file}"
    done
    printf "\n"  # Add spacing between groups
  done
}

## ========================================
## MAIN LOGIC
## ========================================

# Main execution function
#
# Arguments:
#   $@ - Optional: filenames to process
# Exits:
#   0 on success
main() {
  local -a files_array=()

  # Process command-line arguments or use defaults
  if [[ "$#" -gt 0 ]]; then
    files_array=("$@")
    printf "\nUsing command-line arguments as file list\n\n"
  else
    # Use default hard-coded list
    files_array=("document.txt" "report.pdf" "image.png" "script.sh" "data.csv")
  fi

  # Display initial file list
  display_file_list files_array "Initial File List:"
  display_file_count files_array
  display_first_and_last files_array
  display_file_lengths files_array

  # Add new file
  add_file_to_array files_array "backup.tar.gz"
  display_file_list files_array "Updated File List:"

  ## ========================================
  ## BONUS FEATURES
  ## ========================================

  local -a sorted_array=()
  local -a extensions=()
  local -a matches=()

  # Sort and display
  sort_array_alphabetically files_array sorted_array
  display_file_list sorted_array "Sorted File List:"

  # Statistics
  display_longest_and_shortest files_array

  # Filter demonstrations
  filter_by_extension files_array "pdf" "true"
  filter_by_extension files_array "txt" "true"

  # Display unique extensions
  get_unique_extensions files_array extensions
  if [[ "${#extensions[@]}" -gt 0 ]]; then
    local extension_string
    extension_string=$(IFS=', '; echo "${extensions[*]}")
    printf "\n\nUnique extensions found: %s\n\n" "${extension_string}"
  fi

  # Search functionality
  search_files files_array matches "report"

  # Display files grouped by extension
  display_files_by_extension files_array

  exit 0
}

# Script entry point
main "$@"
