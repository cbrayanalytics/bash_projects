#!/usr/bin/env bash

# ==============================================================================
# sanitize.sh
#
# Batch-sanitizes filenames for safe cross-platform usage by normalizing case,
# replacing spaces, removing unsafe characters, enforcing a naming convention,
# and optionally renaming on disk, logging, and creating backups.
# ==============================================================================

# ==============================
# Configuration / Defaults
# ==============================
max_length=255                   # Maximum length of the resulting filename (basename + extension)
default_separator="_"            # Default replacement for whitespace and separator runs
rename_mode=false                # If true, perform interactive renames on disk
preview_mode=false               # If true, only show proposed changes without renaming
separator="${default_separator}" # Active separator (can be overridden via -s)
backup_enabled=false             # If true, write a list of original paths to a backup file
whitelist_mode=false             # If true, only allowed characters are preserved; others are dropped
naming_convention="snake"        # Naming style: snake | kebab | camel | pascal
log_enabled=false                # If true, log each processed item to a dated log file

# ==============================
#  Helper Functions
# ==============================

# display_usage
# Print script usage and available options to stdout.
display_usage() {
  cat <<EOF
Usage: sanitize.sh [options] <file1> [file2 ...]
Options:
  -r              Rename files on disk (with confirmation)
  -p              Preview only (no renames)
  -b              Create backup mapping of original->sanitized
  -s <char>       Replacement separator (_ or -)
  -w              Whitelist mode (only allow safe chars)
  -n <style>      Naming style: snake, kebab, camel, pascal
  -l              Write changes to log file
  -h              Show help
EOF
}

# display_error
# Print a formatted error message to stderr.
# Arguments:
#   $1 - Error message text.
display_error() {
  local msg="$1"
  local error="✗ Error:"
  printf "%s %s\n" "${error}" "${msg}"
}

# log_change
# Append a change record to the log file, if logging is enabled.
# Arguments:
#   $1 - Original path.
#   $2 - Sanitized (final) path.
#   $3 - Status string (RENAMED | FAILED | SKIPPED | PREVIEW).
log_change() {
  local original="$1"
  local sanitized="$2"
  local status="$3"
  local timestamp=""

  # If no log file is configured, exit quietly.
  if [[ ${log_enabled} == "" ]]; then
    return
  fi

  timestamp="$(date +"%y/%m/%d %H:%M:%S")"
  local log_entry="${timestamp} | ${status} | ${original} -> ${sanitized}"
  echo "${log_entry}" >>"${log_file}"
}

# extract_extension
# Return the extension (including the leading dot) for a filename.
# If no dot is present, return an empty string.
# Arguments:
#   $1 - Filename including extension.
extract_extension() {
  local file="$1"

  if [[ "${file}" =~ . ]]; then
    local ext=.${file##*.}
    echo "${ext}"
    return
  else
    echo ""
    return
  fi
}

# extract_basename
# Strip a known extension from a filename and return the base name.
# Arguments:
#   $1 - Filename including extension.
#   $2 - Extension to remove (including leading dot), may be empty.
extract_basename() {
  local filename="$1"
  local extension="$2"

  if [[ -z "${extension}" ]]; then
    echo "${filename}"
  else
    echo "${filename/$extension/}"
  fi
}

# to_lowercase
# Convert the provided text to lowercase.
# Arguments:
#   $1 - Input string.
to_lowercase() {
  local text="$1"
  echo "${text,,}"
}

# replace_spaces
# Replace all space characters in the input text with the given separator.
# Arguments:
#   $1 - Input string.
#   $2 - Separator character/string.
replace_spaces() {
  local text="$1"
  local sep="$2"
  echo "${text// /$sep}"
}

# transliterate_accents
# Replace accented Latin characters with unaccented ASCII equivalents.
# Handles both lowercase and uppercase characters using extglob patterns.
# Arguments:
#   $1 - Input string.
transliterate_accents() {
  shopt -s extglob

  local text=$1

  # lowercase
  text=${text//+([áàäâ])/a}
  text=${text//+([éèëê])/e}
  text=${text//+([íìïî])/i}
  text=${text//+([óòöô])/o}
  text=${text//+([úùüû])/u}
  text=${text//+([ñ])/n}

  # uppercase
  text=${text//+([ÁÀÄÂ])/A}
  text=${text//+([ÉÈËÊ])/E}
  text=${text//+([ÍÌÏÎ])/I}
  text=${text//+([ÓÒÖÔ])/O}
  text=${text//+([ÚÙÜÛ])/U}
  text=${text//+([Ñ])/N}

  echo "${text}"

  shopt -u extglob
}

# remove_special_characters
# Remove all characters that are not alphanumeric, dot, space, or the active separator.
# This is the default "sanitize" mode when whitelist_mode is disabled.
# Arguments:
#   $1 - Input string.
remove_special_characters() {
  local text="$1"
  local chars="[:alnum:]. ${separator}"

  local out="${ch}"
  local i

  for ((i = 0; i < ${#text}; i++)); do
    ch=${text:i:1}
    if [[ $ch == [${chars}] ]]; then
      out+=$ch
    fi
  done

  echo "${out}"

}

# whitelist_filter
# Keep only characters considered safe (alphanumeric, dot, space, separator).
# All other characters are dropped entirely.
# Arguments:
#   $1 - Input string.
whitelist_filter() {
  local text="$1"
  local chars="[:alnum:]. ${separator}"

  out="${ch}"
  local i

  for ((i = 0; i < ${#text}; i++)); do
    ch=${text:i:1}
    if [[ $ch == [${chars}] ]]; then
      out+=${ch}
    fi
  done

  echo "${out}"
}

# collapse_separators
# Replace multiple consecutive separators with a single instance.
# Arguments:
#   $1 - Input string.
#   $2 - Separator character/string.
collapse_separators() {
  local text="$1"
  local sep="$2"
  local double="${sep}${sep}"

  # Iteratively compress repeated separators down to a single separator.
  while [[ $text == *"$double"* ]]; do
    text=${text//"$double"/"$sep"}
  done

  echo "${text}"
}

# trim_separators
# Remove leading and trailing separators from the string.
# Arguments:
#   $1 - Input string.
#   $2 - Separator character/string.
trim_separators() {
  local text="$1"
  local sep="$2"

  while [[ $text =~ ^"$sep" ]]; do
    text=${text/"$sep"/}
  done

  while [[ $text =~ "$sep"$ ]]; do
    text=${text/%"$sep"/}
  done

  echo "${text}"
}

# ensure_valid_start
# Ensure the resulting basename does not start with a dot or underscore.
# If all characters are stripped, return a safe fallback name.
# Arguments:
#   $1 - Input string.
ensure_valid_start() {
  local text="$1"

  # Strip leading dots and underscores (hidden/unwanted names).
  while [[ $text =~ ^"." || $text =~ ^"_" ]]; do
    text=${text:1}
  done

  # Provide a default if nothing remains.
  if [[ -z $text ]]; then
    text="unnamed"
  fi

  echo "${text}"
}

# truncate_to_max
# Truncate a string to the specified maximum length.
# Arguments:
#   $1 - Input string.
#   $2 - Maximum length.
truncate_to_max() {
  local text="$1"
  local max_len="$2"
  local text_len="${#text}"

  if [[ "$text_len" -gt $max_len ]]; then
    echo "${text:0:${max_len}}"
  else
    echo "${text}"
  fi
}

# apply_naming_convention
# Transform a normalized basename to the requested naming convention.
# Assumes the basename already uses the separator consistently.
# Arguments:
#   $1 - Basename (no extension).
#   $2 - Style: snake | kebab | camel | pascal.
#   $3 - Separator currently used in the basename.
apply_naming_convention() {
  local basename="$1"
  local style="$2"
  local sep="$3"

  case "$style" in
  "snake")
    # Snake case is the normalized default; no additional transform required.
    echo "${basename}"
    return
    ;;
  "kebab")
    # Replace the configured separator with a dash.
    basename="${basename//"$sep"/"-"}"
    echo "${basename}"
    return
    ;;
  "camel")
    # First word is lowercase, subsequent words are capitalized.
    local words
    IFS="${sep}" read -ra words <<<"${basename}"

    local word_len="${#words[@]}"
    if [[ $word_len -eq 0 ]]; then
      echo "${basename}"
      return
    fi

    local result="${words[0],,}"

    for ((i = 1; i < ${#words[@]}; i++)); do
      local word_lower="${words[i],,}"
      local word_first_cap="${word_lower^}"
      result+="${word_first_cap}"
    done

    echo "${result}"
    ;;
  "pascal")
    # All words are capitalized and concatenated.
    local words
    IFS="${sep}" read -ra words <<<"${basename}"

    local result

    for ((i = 0; i < ${#words[@]}; i++)); do
      local word_lower="${words[i],,}"
      local word_first_cap="${word_lower^}"
      result+="${word_first_cap}"
    done

    echo "${result}"
    ;;
  *)
    # Fallback: return basename unchanged if style is unknown.
    echo "${basename}"
    ;;
  esac
}

# generate_unique_identifier
# Ensure the sanitized filename does not collide with an existing file.
# If a collision exists, append an incrementing numeric suffix before the extension.
# Arguments:
#   $1 - Target directory.
#   $2 - Candidate filename (basename + extension).
generate_unique_identifier() {
  local dir="$1"
  local sanitized_name="$2"

  local candidate="${sanitized_name}"
  local counter=1
  local base ext

  # Loop until an unused filename is found.
  while [[ -e "${dir}/${candidate}" ]]; do
    ext=$(extract_extension "${candidate}")
    base=$(extract_basename "${candidate}" "${ext}")

    candidate="${base}_${counter}${ext}"
    ((counter++))
  done

  echo "${candidate}"
}

# sanitize_basename
# Run the full normalization pipeline for a basename (no extension).
# Steps:
#   1) Transliterate accents.
#   2) Convert to lowercase.
#   3) Replace spaces with configured separator.
#   4) Remove or whitelist non-safe characters.
#   5) Collapse repeated separators.
#   6) Trim leading/trailing separators.
#   7) Ensure the name does not start with dot/underscore.
#   8) Apply the requested naming convention.
#
# Arguments:
#   $1 - Original basename.
#   $2 - Separator to use.
#   $3 - Naming convention.
#   $4 - Boolean: use whitelist mode.
#   $5 - nameref to an array that will receive human-readable change descriptions.
#   $6 - nameref to a string that will receive the final sanitized basename.
sanitize_basename() {
  local basename="$1"
  local sep="$2"
  local style="$3"
  local use_whitelist="$4"

  local -n _out_changes="$5"
  local -n _out_current="$6"

  current="${basename}"
  local original="${basename}"
  local new

  ## 1) Accents
  new=$(transliterate_accents "${current}")
  if ! [[ $new == "$current" ]]; then
    changes+=("Replaced accented characters")
    current="${new}"
  fi

  ## 2) lowercase
  new=$(to_lowercase "${current}")
  if ! [[ $new == "$current" ]]; then
    changes+=("Converted to lowercase")
    current="${new}"
  fi

  ## 3) spaces -> separator
  if [[ $current =~ " " ]]; then
    new=$(replace_spaces "${current}" "${sep}")
    changes+=("Replaced spaces with ${sep}")
    current="${new}"
  fi

  ## 4) remove or whitelist special characters
  if "${use_whitelist}"; then
    new=$(whitelist_filter "${current}")
    if ! [[ $new == "$current" ]]; then
      changes+=("Removed non-whitelisted characters")
      current="${new}"
    fi
  else
    new=$(remove_special_characters "${current}")
    if ! [[ $new == "$current" ]]; then
      changes+=("Removed special characters")
      current="${new}"
    fi
  fi

  ## 5) collapse separators
  new=$(collapse_separators "${current}" "${sep}")
  if ! [[ $new == "$current" ]]; then
    changes+=("Collapsed multiple separators")
    current="${new}"
  fi

  ## 6) Trim separators
  new=$(trim_separators "${current}" "${sep}")
  if ! [[ $new == "$current" ]]; then
    changes+=("Trimmed leading/trailing separators")
    current="${new}"
  fi

  ## 7) ensure valid start
  new=$(ensure_valid_start "${current}")
  if ! [[ $new == "$current" ]]; then
    changes+=("Adjusted leading characters (no dot/dash)")
    current="${new}"
  fi

  ## 8) apply naming convention
  new=$(apply_naming_convention "${current}" "${style}" "${sep}")
  if ! [[ $new == "$current" ]]; then
    changes+=("Applied naming convention: ${style}")
    current="${new}"
  fi

  _out_current="${current}"
  _out_changes=("${changes[@]}")
}

# process_single_filename
# Process a single file path:
#   - Compute sanitized name,
#   - Avoid collisions,
#   - Optionally truncate,
#   - Display a per-file report,
#   - Optionally rename with confirmation and log the outcome.
# Arguments:
#   $1 - Path to file or directory to process.
process_single_filename() {
  local path="$1"
  local changes=()
  local sanitized_base
  local dir name ext base sanitized_name truncated_name final_name

  cat <<EOF

════════════════════════════════════════
Processing: ${path}
════════════════════════════════════════
EOF

  # Validate existence before further work.
  if [[ ! -e "${path}" ]]; then
    printf "Original:    %s\n" "${path}"
    printf "Sanitized:   (skipped - file not found)\n"
    return
  fi

  # Separate directory, name, basename, and extension.
  dir=${path%/*}
  name=${path##*/}

  ext=$(extract_extension "${name}")
  base=$(extract_basename "${name}" "${ext}")

  # Run the basename through the sanitization pipeline.
  sanitize_basename "${base}" "${separator}" "${naming_convention}" "${whitelist_mode}" changes sanitized_base
  sanitized_name="${sanitized_base}${ext}"

  # Enforce maximum filename length if necessary.
  truncated_name=$(truncate_to_max "${sanitized_name}" "${max_length}")
  if [[ ! $truncated_name == "${sanitized_name}" ]]; then
    changes+=("Truncated to ${max_length} characters")
    sanitized_name="${truncated_name}"
  fi

  # Avoid collisions by generating a unique filename if needed.
  final_name=$(generate_unique_identifier "${dir}" "${sanitized_name}")
  if [[ ! $final_name == "${sanitized_name}" ]]; then
    collect+=("Adjusted to avoid collision (appended number)")
  fi

  cat <<EOF
Original:    ${name}
Sanitized:   ${final_name}

EOF

  # Report all transformations applied to this filename.
  if [[ ! ${#changes[@]} -eq 0 ]]; then
    printf "Changes applied:\n"

    for item in "${changes[@]}"; do
      printf "  ✓ %s\n" "${item}"
    done

    if [[ ! ${ext} == "" ]]; then
      printf "  ✓ Preserved extension: %s\n" "${ext}"
    fi
  else
    printf "No changes needed."
  fi
  printf "\n"

  # If rename mode is enabled (and not in preview), prompt and rename on disk.
  if "${rename_mode}" && ! "${preview_mode}"; then
    read -r -n 1 -p "Rename file on disk? [y/N]: " answer
    printf "\n"
    if [[ $answer == "y" || $answer == "Y" ]]; then
      local old_path="${dir}/${name}"
      local new_path="${dir}/${final_name}"
      if mv "${old_path}" "${new_path}" 2>/dev/null; then
        printf "Renamed %s -> %s\n" "${old_path}" "${new_path}"
        log_change "${old_path}" "${new_path}" "RENAMED"
      else
        printf "Failed to rename %s\n" "${old_path}"
        log_change "${old_path}" "${final_name}" "FAILED"
      fi
    else
      printf "Skipped renaming.\n"
      log_change "${path}" "${final_name}" "SKIPPED"
    fi
  else
    # In preview mode, or when rename mode is disabled, only log the preview.
    log_change "${path}" "${final_name}" "PREVIEW"
  fi
}

# backup_original_names
# Recursively collect and write the original file paths to a backup file.
# This does not rename anything; it only records current names.
# Arguments:
#   $@ - List of files/directories to back up.
backup_original_names() {
  local backup_list=("$@")
  local current_date
  current_date=$(date +"%y%m%d")

  for file in "${backup_list[@]}"; do
    if [[ -d "${file}" ]]; then
      # Recurse into subdirectories.
      backup_original_names "${file}"/*
    else
      printf "%s\n" "${file}" >>"${backup_file}"
    fi
  done
}

# process_directory_recursive
# Walk a directory tree and process each regular file it contains.
# Arguments:
#   $1 - Directory root to process.
process_directory_recursive() {
  local dir="$1"

  for file in "$dir"/*; do
    if [[ -d $file ]]; then
      process_directory_recursive "${file}"
    elif [[ -f $file ]]; then
      process_single_filename "${file}"
    else
      continue
    fi
  done
}

## ==============================
## Main
## ==============================

# main
# Entry point:
#   - Parse CLI options,
#   - Set global flags and file paths,
#   - Optionally generate a backup file,
#   - Iterate over positional targets (files/directories),
#   - Print a summary and preview reminder if applicable.
main() {
  positional_files=()

  # Parse option flags (must precede positional arguments).
  while [[ "$#" && "$1" =~ ^- ]]; do
    arg="$1"

    case "${arg}" in
    "-r")
      rename_mode=true
      ;;
    "-p")
      preview_mode=true
      ;;
    "-b")
      backup_enabled=true
      ;;
    "-s")
      shift
      separator="$1"
      ;;
    "-l")
      log_enabled=true
      ;;
    "-w")
      whitelist_mode=true
      ;;
    "-n")
      shift
      naming_convention="$1"
      ;;
    "-h")
      display_usage
      exit 0
      ;;
    *)
      display_error "Unknown option: ${arg}"
      display_usage
      exit 1
      ;;
    esac
    shift
  done

  # Require at least one path to process.
  if [[ "$#" -eq 0 ]]; then
    display_error "No filenames provided."
    display_usage
    exit 1
  fi

  positional_files=("$@")
  current_date=$(date +"%Y-%m-%d")

  # Initialize logging if requested.
  if "${log_enabled}"; then
    log_file="sanitize_log_${current_date}.log"
  fi

  # Initialize backup file if requested and capture original names.
  if "${backup_enabled}"; then
    local backup_file="sanitize_backup_${current_date}.txt"

    backup_original_names "${positional_files[@]}"
    printf "Backup of original filenames saved to: %s\n" "${backup_file}"
  fi

  processed_count=0

  # Iterate over all files/directories passed on the command line.
  for file in "${positional_files[@]}"; do
    if [[ -d "${file}" ]]; then
      process_directory_recursive "${file}"
    else
      process_single_filename "${file}"
    fi
    ((processed_count += 1))
  done

  cat <<EOF
════════════════════════════════════════
Summary: ${processed_count} file/directory processed
════════════════════════════════════════
EOF

  if "${preview_mode}"; then
    printf "Note: Preview mode only. No files were renamed. Use -r to rename.\n"
  fi

  exit 0
}

## main/testing
main "$@"
