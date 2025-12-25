#!/usr/bin/env bash

## ========================================
## GLOBAL VARIABLES
## ========================================

declare -a files

## ========================================
## HELPER FUNCTIONS ⚙️
## ========================================

display_usage() {
  cat <<EOF

Usage: ./file_list.sh [filename1] [filename2] ...

If no arguments provided, uses default file list.

Examples:
  ./file_list.sh
  ./file_list.sh document.txt report.pdf image.png

EOF
}

display_error() {
  local msg="$1"
  printf "✗ Error: %s\n" "${msg}"
}

## ========================================
## ARRAY DISPLAY FUNCTIONS 📋
## ========================================

display_file_list() {
  local -n file_array_ref="$1"

  printf "\n%s\n" "File list:"
  printf "%s\n" "---------"

  for index in "${!file_array_ref[@]}"; do
    printf "[%s] %s\n" "${index}" "${file_array_ref[${index}]}"
  done

  printf "\n"
}

display_file_count() {
  local -n file_array_ref="$1"
  local count="${#file_array_ref[@]}"

  printf "\nTotal files: %s\n" "${#file_array_ref[@]}"
}

display_first_and_last() {
  local -n file_array_ref="$1"
  local first="${file_array_ref[0]}"
  local last="${file_array_ref[-1]}"

  printf "\nFirst file: %s\n" "${first}"
  printf "Last file: %s\n" "${last}"
  printf "\n"
}

display_file_lengths() {
  local -n file_array_ref="$1"

  printf "\n%s\n" "File lengths:"
  printf "%s\n" "-------------"

  for file in "${file_array_ref[@]}"; do
    local length="${#file}"
    printf "%s - %s characters\n" "${file}" "${length}"
  done

  printf "\n"
}

## ========================================
## ARRAY MODIFICATION FUNCTIONS ✏️
## ========================================

add_file_to_array() {
  local -n file_array_ref="$1"
  local new_filename="$2"

  printf "\nAdding new file: %s\n" "${new_filename}"

  file_array_ref+=("${new_filename}")

  local new_count
  new_count="${#file_array_ref[@]}"

  printf "Updated total: %s files\n" "${new_count}"
}

## ========================================
## BONUS FUNCTIONS 🎁
## ========================================

sort_array_alphabetically() {
  local -n file_array_ref="$1"

  printf "\n%s\n" "Sorting files alphabetically..."
  printf "\n"

  IFS=$'\n'
  file_array_ref=("$(sort <<<"${file_array_ref[*]}")")
  unset IFS
}

filter_by_extension() {
  local -n file_array_ref="$1"
  local extension="$2"

  printf "\n%s %s\n" "Filtering files by extension:" "${extension}"
  printf "%s\n" "-----------------------------------"

  declare -a filtered_array

  for filename in "${file_array_ref[@]}"; do
    if [[ "${filename}" =~ . ]]; then
      local file_extension="${filename##*.}"

      if [[ "${file_extension}" == "${extension}" ]]; then
        filtered_array+=("${filename}")
      fi
    fi
  done

  if [[ "${#filtered_array[@]}" -eq 0 ]]; then
    printf "\n%s %s\n" "No files found with extension: " "${extension}"
  else
    for file in "${filtered_array[@]}"; do
      printf " - %s\n" "${file}"
    done
  fi

  printf "\n"
  echo "${filtered_array[@]}"
}

find_longest_filename() {
  local -n array_ref="$1"
  local longest
  local max_length=0

  if [[ "${#array_ref[@]}" -eq 0 ]]; then
    printf "%s %s" "No-File" "0"
    return
  fi

  for filename in "${array_ref[@]}"; do
    local current_length="${#filename}"

    if [[ "${current_length}" -gt "${max_length}" ]]; then
      max_length="${current_length}"
      longest="${filename}"
    fi
  done

  printf "%s %s" "${longest}" "${max_length}"

}

find_shortest_filename() {
  local -n array_ref="$1"

  if [[ "${#array_ref[@]}" -eq 0 ]]; then
    printf "%s %s" "No-File" "0"
    return
  fi

  local shortest="${array_ref[0]}"
  local min_length="${#shortest}"

  for filename in "${array_ref[@]}"; do
    local current_length="${#filename}"

    if [[ "${current_length}" -lt "${min_length}" ]]; then
      min_length="${current_length}"
      shortest="${filename}"
    fi
  done

  printf "%s %s" "${shortest}" "${min_length}"
}

display_longest_and_shortest() {
  local -n array_ref="$1"
  local longest longest_len shortest shortest_len

  printf "\n%s\n" "Filename Statistics:"
  printf "%s\n" "--------------------"

  read shortest shortest_len <<<"$(find_shortest_filename array_ref)"
  read longest longest_len <<<"$(find_longest_filename array_ref)"

  printf "Longest: %s (%s characters)\n" "${longest}" "${longest_len}"
  printf "Shortest: %s (%s characters)\n" "${shortest}" "${shortest_len}"
  printf "\n"
}

main() {
  file_array=("second.txt" "fourth_test_file.log" "first_long_file_name.txt")

  display_longest_and_shortest file_array
}

main "$@"
