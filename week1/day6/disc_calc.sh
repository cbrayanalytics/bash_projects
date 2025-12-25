#!/usr/bin/env bash

# disk_calc.sh
#
# Disk space calculator and analyzer.
#
# Features:
#   - Convert bytes to KB/MB/GB/TB (binary or SI units)
#   - Reverse conversion from units back to bytes
#   - Analyze one or more files (sizes, totals, percentages)
#   - Scan a directory and summarize contents
#   - Export per-file data to CSV
#   - Estimate transfer time at a given throughput
#   - Compare a size against common storage media with progress bars
#
# Usage examples:
#   ./disk_calc.sh 1536000
#   ./disk_calc.sh reverse 5 GB
#   ./disk_calc.sh file document.pdf
#   ./disk_calc.sh file *.txt
#   ./disk_calc.sh scan /var/log
#   ./disk_calc.sh transfer 1073741824 100
#   ./disk_calc.sh compare 5000000000
#   ./disk_calc.sh file-csv /var/log sizes.csv

set -o errexit
set -o nounset
set -o pipefail

## ========================================
## CONFIGURATION & GLOBALS
## ========================================

# Binary (base 1024) conversion factors
KB_FACTOR=1024
MB_FACTOR=1048576       # 1024^2
GB_FACTOR=1073741824    # 1024^3
TB_FACTOR=1099511627776 # 1024^4

# SI/Decimal (base 1000) conversion factors
KB_FACTOR_SI=1000
MB_FACTOR_SI=1000000       # 1000^2
GB_FACTOR_SI=1000000000    # 1000^3
TB_FACTOR_SI=1000000000000 # 1000^4

# Display settings
DECIMAL_PRECISION=2 # Number of decimal places for floating-point output
USE_SI_UNITS=true   # true: SI (base 1000), false: binary (base 1024)
USE_COLOR=true      # true to enable ANSI colors

# ANSI color codes (only used if USE_COLOR=true)
COLOR_HEADER="\033[1;36m"
COLOR_RESULT="\033[1;32m"
COLOR_RESET="\033[0m"

## ========================================
## HELPER FUNCTIONS ⚙️
## ========================================

# display_usage
# Print usage information, supported operations, and examples.
display_usage() {
    cat <<EOF
Usage: ./disk_calc.sh <bytes>
       ./disk_calc.sh reverse <value> <unit>
       ./disk_calc.sh file <filename> [filename2...]
       ./disk_calc.sh scan <directory>
       ./disk_calc.sh transfer <bytes> <speed_MBps>
       ./disk_calc.sh compare <bytes>
       ./disk_calc.sh file-csv <directory> <output.csv>

Units: B, KB, MB, GB, TB

Options:
  --si        Use SI (base 1000) instead of binary (base 1024)
  --no-color  Disable colored output

Examples:
  ./disk_calc.sh 1536000
  ./disk_calc.sh reverse 5 GB
  ./disk_calc.sh file document.pdf
  ./disk_calc.sh file *.txt
  ./disk_calc.sh scan /var/log
  ./disk_calc.sh transfer 1073741824 100
  ./disk_calc.sh compare 5000000000
  ./disk_calc.sh file-csv /var/log sizes.csv
EOF
}

# display_error
# Print a formatted error message to stderr.
#
# Arguments:
#   $1 - Error message text
display_error() {
    local message="$1"
    printf "✗ Error: %s\n" "${message}" >&2
}

# colorize
# Print a string with an ANSI color code, if colors are enabled.
#
# Arguments:
#   $1 - Text string to display
#   $2 - Color code
colorize() {
    local text="$1"
    local color_code="$2"

    if [[ "${USE_COLOR}" == "true" ]]; then
        printf "%b%s%b\n" "${color_code}" "${text}" "${COLOR_RESET}"
    else
        printf "%s\n" "${text}"
    fi
}

# is_number
# Test whether a string is an integer (optionally signed).
#
# Arguments:
#   $1 - Value to check
#
# Returns:
#   0 if value is an integer, 1 otherwise.
is_number() {
    local value="$1"
    [[ "${value}" =~ ^-?[0-9]+$ ]]
}

# format_with_commas
# Format a numeric value with thousands separators and a fixed scale.
#
# Arguments:
#   $1 - Number to format
format_with_commas() {
    local number="$1"
    local result
    result=$(printf "%'.${DECIMAL_PRECISION}f\n" "${number}")
    printf "%s\n" "${result}"
}

# get_file_size
# Return the size of a file in bytes.
#
# Arguments:
#   $1 - File path
#
# Output:
#   Size in bytes on stdout.
# Returns:
#   0 on success, 1 on failure.
get_file_size() {
    local filename="$1"

    if [[ ! -f "${filename}" ]]; then
        display_error "File not found: ${filename}"
        return 1
    fi

    # Try Linux stat(1)
    if size=$(stat -c %s "${filename}" 2>/dev/null); then
        printf "%s\n" "${size}"
        return 0
    # Try macOS/BSD stat(1)
    elif size=$(stat -f%z "${filename}" 2>/dev/null); then
        printf "%s\n" "${size}"
        return 0
    else
        display_error "Unable to determine file size: ${filename}"
        return 1
    fi
}

## ========================================
## CONVERSION FUNCTIONS 🔄
## ========================================

# bytes_to_kb
# Convert bytes to KB or KiB, depending on USE_SI_UNITS.
#
# Arguments:
#   $1 - Bytes value
#   $2 - Decimal precision for bc
bytes_to_kb() {
    local bytes="$1"
    local scale="$2"
    local factor result

    if [[ "${USE_SI_UNITS}" == "true" ]]; then
        factor="${KB_FACTOR_SI}"
    else
        factor="${KB_FACTOR}"
    fi

    result=$(bc <<<"scale=${scale}; ${bytes} / ${factor}")
    printf "%s\n" "${result}"
}

# bytes_to_mb
# Convert bytes to MB or MiB.
bytes_to_mb() {
    local bytes="$1"
    local scale="$2"
    local factor result

    if [[ "${USE_SI_UNITS}" == "true" ]]; then
        factor="${MB_FACTOR_SI}"
    else
        factor="${MB_FACTOR}"
    fi

    result=$(bc <<<"scale=${scale}; ${bytes} / ${factor}")
    printf "%s\n" "${result}"
}

# bytes_to_gb
# Convert bytes to GB or GiB.
bytes_to_gb() {
    local bytes="$1"
    local scale="$2"
    local factor result

    if [[ "${USE_SI_UNITS}" == "true" ]]; then
        factor="${GB_FACTOR_SI}"
    else
        factor="${GB_FACTOR}"
    fi

    result=$(bc <<<"scale=${scale}; ${bytes} / ${factor}")
    printf "%s\n" "${result}"
}

# bytes_to_tb
# Convert bytes to TB or TiB.
bytes_to_tb() {
    local bytes="$1"
    local scale="$2"
    local factor result

    if [[ "${USE_SI_UNITS}" == "true" ]]; then
        factor="${TB_FACTOR_SI}"
    else
        factor="${TB_FACTOR}"
    fi

    result=$(bc <<<"scale=${scale}; ${bytes} / ${factor}")
    printf "%s\n" "${result}"
}

# determine_best_unit
# Choose the most appropriate unit (KB/MB/GB/TB or KiB/MiB/GiB/TiB)
# for the given byte count.
#
# Arguments:
#   $1 - Bytes value
#
# Output:
#   "<value> <unit>" on stdout.
determine_best_unit() {
    local bytes="$1"
    local kb mb gb tb

    kb=$(bytes_to_kb "${bytes}" "${DECIMAL_PRECISION}")
    mb=$(bytes_to_mb "${bytes}" "${DECIMAL_PRECISION}")
    gb=$(bytes_to_gb "${bytes}" "${DECIMAL_PRECISION}")
    tb=$(bytes_to_tb "${bytes}" "${DECIMAL_PRECISION}")

    if (($(echo "${tb} >= 1" | bc -l))); then
        echo "${tb} TB"
    elif (($(echo "${gb} >= 1" | bc -l))); then
        echo "${gb} GB"
    elif (($(echo "${mb} >= 1" | bc -l))); then
        echo "${mb} MB"
    elif (($(echo "${kb} >= 1" | bc -l))); then
        echo "${kb} KB"
    else
        echo "${bytes} B"
    fi
}

# unit_to_bytes
# Convert a value+unit pair back into raw bytes.
#
# Arguments:
#   $1 - Value (numeric)
#   $2 - Unit (B, KB, MB, GB, TB)
#
# Output:
#   Bytes as an integer on stdout.
unit_to_bytes() {
    local value="$1"
    local unit="$2"
    local unit_upper="${unit^^}"
    local bc_command result

    case "${unit_upper}" in
    B)
        echo "${value}"
        return 0
        ;;
    KB)
        if [[ "${USE_SI_UNITS}" == "true" ]]; then
            bc_command="scale=${DECIMAL_PRECISION}; ${value} * ${KB_FACTOR_SI}"
        else
            bc_command="scale=${DECIMAL_PRECISION}; ${value} * ${KB_FACTOR}"
        fi
        ;;
    MB)
        if [[ "${USE_SI_UNITS}" == "true" ]]; then
            bc_command="scale=${DECIMAL_PRECISION}; ${value} * ${MB_FACTOR_SI}"
        else
            bc_command="scale=${DECIMAL_PRECISION}; ${value} * ${MB_FACTOR}"
        fi
        ;;
    GB)
        if [[ "${USE_SI_UNITS}" == "true" ]]; then
            bc_command="scale=${DECIMAL_PRECISION}; ${value} * ${GB_FACTOR_SI}"
        else
            bc_command="scale=${DECIMAL_PRECISION}; ${value} * ${GB_FACTOR}"
        fi
        ;;
    TB)
        if [[ "${USE_SI_UNITS}" == "true" ]]; then
            bc_command="scale=${DECIMAL_PRECISION}; ${value} * ${TB_FACTOR_SI}"
        else
            bc_command="scale=${DECIMAL_PRECISION}; ${value} * ${TB_FACTOR}"
        fi
        ;;
    *)
        display_error "Invalid unit: ${unit}"
        exit 1
        ;;
    esac

    result=$(echo "${bc_command}" | bc -l)
    printf "%.f\n" "${result}"
}

## ========================================
## DISPLAY FUNCTIONS 🖥️
## ========================================

# display_header
# Render the main header banner.
display_header() {
    local header
    header=$(colorize "Disk Space Calculator" "${COLOR_HEADER}")
    cat <<EOF
╔════════════════════════════════════════╗
║         ${header}          ║
╚════════════════════════════════════════╝

EOF
}

# display_conversion_table
# Show a formatted table with all unit conversions for a byte value.
#
# Arguments:
#   $1 - Bytes value
display_conversion_table() {
    local bytes="$1"
    local kb mb gb tb formatted_bytes

    kb=$(bytes_to_kb "${bytes}" "${DECIMAL_PRECISION}")
    mb=$(bytes_to_mb "${bytes}" "${DECIMAL_PRECISION}")
    gb=$(bytes_to_gb "${bytes}" "${DECIMAL_PRECISION}")
    tb=$(bytes_to_tb "${bytes}" "${DECIMAL_PRECISION}")

    formatted_bytes="$(format_with_commas "${bytes}")"
    local b_label="Bytes"
    local b_abbr="B"

    local kb_label mb_label gb_label tb_label
    local kb_abbr mb_abbr gb_abbr tb_abbr

    if [[ "${USE_SI_UNITS}" == "true" ]]; then
        kb_label="Kilobytes"
        kb_abbr="KB"
        mb_label="Megabytes"
        mb_abbr="MB"
        gb_label="Gigabytes"
        gb_abbr="GB"
        tb_label="Terabytes"
        tb_abbr="TB"
    else
        kb_label="Kibibytes"
        kb_abbr="KiB"
        mb_label="Mebibytes"
        mb_abbr="MiB"
        gb_label="Gibibytes"
        gb_abbr="GiB"
        tb_label="Tebibytes"
        tb_abbr="TiB"
    fi

    cat <<EOF
Input: ${formatted_bytes} bytes

┌────────────────────────────────────────┐
│ Conversions:                           │
├────────────────────────────────────────┤
EOF

    # Total border width is 42 chars: ┌ + 40 content + ┐
    local total_width=40 # Content area between borders
    local label_width=12 # Width for label column
    local abbr_width=2   # Width for unit abbreviation (rough)
    local value_width=$((total_width - label_width - abbr_width))

    printf "│ %-${label_width}s %-${value_width}s│\n" "${b_label}" "${formatted_bytes} ${b_abbr}"
    printf "│ %-${label_width}s %-${value_width}s│\n" "${kb_label}" "${kb} ${kb_abbr}"
    printf "│ %-${label_width}s %-${value_width}s│\n" "${mb_label}" "${mb} ${mb_abbr}"
    printf "│ %-${label_width}s %-${value_width}s│\n" "${gb_label}" "${gb} ${gb_abbr}"
    printf "│ %-${label_width}s %-${value_width}s│\n" "${tb_label}" "${tb} ${tb_abbr}"

    cat <<EOF
└────────────────────────────────────────┘
EOF
}

# display_best_representation
# Display the most human-friendly representation of a byte value.
#
# Arguments:
#   $1 - Bytes value
display_best_representation() {
    local bytes="$1"
    local best_value best_unit colored_result

    read -r best_value best_unit <<<"$(determine_best_unit "${bytes}")"
    colored_result="$(colorize "${best_value} ${best_unit}" "${COLOR_RESULT}")"

    printf "Best Representation: %s\n" "${colored_result}"
}

## ========================================
## FILE OPERATIONS 📁
## ========================================

# process_single_file
# Display detailed conversion info for a single file.
#
# Arguments:
#   $1 - Filename
process_single_file() {
    local filename="$1"
    local bytes

    bytes="$(get_file_size "${filename}")" || return

    # Treat non-positive sizes as non-actionable.
    if [[ "${bytes}" -le 0 ]]; then
        return
    fi

    printf "File: %s\n\n" "${filename}"
    display_conversion_table "${bytes}"
    display_best_representation "${bytes}"
}

# process_multiple_files
# Aggregate and display a table for multiple files, including
# per-file percentages of the total.
#
# Arguments:
#   $@ - Filenames
process_multiple_files() {
    local filenames_array=("$@")

    printf "\nAnalyzing multiple files...\n\n"

    local total_bytes=0
    local total_formatted
    local -A file_sizes=()

    for filename in "${filenames_array[@]}"; do
        local size
        size="$(get_file_size "${filename}")" || continue
        file_sizes["${filename}"]="${size}"
        total_bytes=$((total_bytes + size))
    done

    if [[ "${total_bytes}" -eq 0 ]]; then
        display_error "No valid files to process"
        return 1
    fi

    printf "┌───────────────────────────────────────────────────────────┐\n"
    printf "| %-23s | %12s | %9s | %4s |\n" "File" "Size (Bytes)" "Size (MB)" "%"
    printf "├───────────────────────────────────────────────────────────┤\n"

    local filename
    for filename in "${!file_sizes[@]}"; do
        local bytes="${file_sizes[$filename]}"
        local file_only="${filename##*/}"
        local mb formatted_bytes percentage percentage_rounded

        mb="$(bytes_to_mb "${bytes}" "${DECIMAL_PRECISION}")"
        formatted_bytes="$(format_with_commas "${bytes}")"

        # Use bc to avoid integer division truncation if desired later;
        # for now this is integer percentage of total.
        percentage=$((bytes * 100 / total_bytes))
        percentage_rounded="${percentage}"

        printf "| %-23s | %12s | %9s | %3d%% |\n" \
            "${file_only:0:22}" "${formatted_bytes}" "${mb}" "${percentage_rounded}"
    done

    printf "└───────────────────────────────────────────────────────────┘\n"

    local total_formatted
    total_formatted=$(format_with_commas "${total_bytes}")
    read -r total_value total_unit <<<"$(determine_best_unit "${total_bytes}")"

    printf "\nTotal: %s bytes (%s %s)\n" "${total_formatted}" "${total_value}" "${total_unit}"
}

## ========================================
## REVERSE CONVERSION MODE 🔄
## ========================================

# reverse_convert
# Convert a value+unit pair into bytes and display the result.
#
# Arguments:
#   $1 - Value
#   $2 - Unit
reverse_convert() {
    local value="$1"
    local unit="$2"
    local bytes formatted

    if ! is_number "${value}"; then
        display_error "Value must be a number"
        exit 1
    fi

    bytes="$(unit_to_bytes "${value}" "${unit}")"
    formatted="$(format_with_commas "${bytes}")"

    printf "Converting: %s %s to bytes\n" "${value}" "${unit}"
    printf "Result: %s bytes\n" "${formatted}"
}

## ========================================
## BONUS FUNCTIONS 🎁
## ========================================

# show_storage_comparison
# Compare a byte value against common storage media (CD/DVD/BD/USB)
# and show textual percentages plus a progress bar for each tier.
#
# Arguments:
#   $1 - Bytes value
show_storage_comparison() {
    local bytes="$1"
    local cd_size=$((700 * MB_FACTOR))        # 700 MB
    local dvd_size=$(((47 * GB_FACTOR) / 10)) # ~4.7 GB
    local bd_size=$((25 * GB_FACTOR))         # 25 GB
    local usb_size=$((32 * GB_FACTOR))        # 32 GB

    printf "\nStorage Media Comparison:\n"
    printf "─────────────────────────\n"

    if ((bytes < cd_size)); then
        local cd_percent
        cd_percent=$(bc <<<"scale=${DECIMAL_PRECISION}; ${bytes} / ${cd_size} * 100")
        printf "CD (700MB):  %s%% full\n" "${cd_percent}"
        draw_progress_bar "${bytes}" "${cd_size}"
    fi

    if ((bytes < dvd_size)); then
        local dvd_percent
        dvd_percent=$(bc <<<"scale=${DECIMAL_PRECISION}; ${bytes} / ${dvd_size} * 100")
        printf "DVD (4.7GB): %s%% full\n" "${dvd_percent}"
        draw_progress_bar "${bytes}" "${dvd_size}"
    fi

    if ((bytes < bd_size)); then
        local bd_percent
        bd_percent=$(bc <<<"scale=${DECIMAL_PRECISION}; ${bytes} / ${bd_size} * 100")
        printf "BD (25GB):   %s%% full\n" "${bd_percent}"
        draw_progress_bar "${bytes}" "${bd_size}"
    fi

    if ((bytes < usb_size)); then
        local usb_percent
        usb_percent=$(bc <<<"scale=${DECIMAL_PRECISION}; ${bytes} / ${usb_size} * 100")
        printf "USB (32GB):  %s%% full\n" "${usb_percent}"
        draw_progress_bar "${bytes}" "${usb_size}"
    fi

    printf "─────────────────────────\n"
}

# draw_progress_bar
# Render a simple progress bar for current/total, using DECIMAL_PRECISION.
#
# Arguments:
#   $1 - Current value
#   $2 - Total value
draw_progress_bar() {
    local current="$1"
    local total="$2"
    local bar_width=40

    local percent
    percent
    percent=$(bc <<<"scale=${DECIMAL_PRECISION}; 100 * ${current} / ${total}")

    # filled must be integer: scale=0 ensures truncation.
    local filled
    filled
    filled=$(bc <<<"scale=0; ${bar_width} * ${percent} / 100")

    printf "["

    local i
    for ((i = 0; i < filled; i++)); do
        printf "█"
    done

    for ((i = filled; i < bar_width; i++)); do
        printf " "
    done

    printf "] %s%%\n" "${percent}"
}

# export_to_csv
# Write CSV lines to an output file with a standard header.
#
# Arguments:
#   $1 - Name of an array variable (indirect expansion)
#   $2 - Output CSV filename
export_to_csv() {
    local data_array_ref="$1"
    local output_file="$2"
    local -a data_array=("${!data_array_ref}")
    local header="Filename,Bytes,KB,MB,GB,TB"

    printf "%s\n" "${header}" >>"${output_file}"

    local entry
    for entry in "${data_array[@]}"; do
        printf "%s\n" "${entry}" >>"${output_file}"
    done

    printf "Exported to: %s\n" "${output_file}"
}

# scan_directory_to_csv
# Scan a directory recursively, compute per-file conversions, and export
# them to a CSV file.
#
# Arguments:
#   $1 - Directory path
#   $2 - Output CSV filename
scan_directory_to_csv() {
    local directory="$1"
    local output_file="$2"
    local -a file_list=()
    local -a csv_lines=()

    mapfile -d '' file_list < <(find "${directory}" -type f -print0)

    local filename
    for filename in "${file_list[@]}"; do
        local bytes kb mb gb tb
        bytes="$(get_file_size "${filename}")" || continue

        kb="$(bytes_to_kb "${bytes}" "${DECIMAL_PRECISION}")"
        mb="$(bytes_to_mb "${bytes}" "${DECIMAL_PRECISION}")"
        gb="$(bytes_to_gb "${bytes}" "${DECIMAL_PRECISION}")"
        tb="$(bytes_to_tb "${bytes}" "${DECIMAL_PRECISION}")"

        # Quote filename to protect commas.
        csv_lines+=("\"${filename}\",${bytes},${kb},${mb},${gb},${tb}")
    done

    export_to_csv csv_lines[@] "${output_file}"
}

# scan_directory
# Recursively scan a directory and feed results into process_multiple_files.
#
# Arguments:
#   $1 - Directory path
scan_directory() {
    local directory="$1"
    local -a file_list=()

    mapfile -d '' file_list < <(find "${directory}" -type f -print0)

    printf "\n\nScanning directory: %s\n\n" "${directory}"
    process_multiple_files "${file_list[@]}"
}

# calculate_transfer_time
# Estimate transfer time for a given size at a given throughput (MB/s).
#
# Arguments:
#   $1 - Bytes value
#   $2 - Speed in MB/s
calculate_transfer_time() {
    local bytes="$1"
    local speed_mbps="$2"
    local megabytes seconds minutes hours

    megabytes=$(bytes_to_mb "${bytes}" "${DECIMAL_PRECISION}")
    seconds=$(bc <<<"scale=0; ${megabytes} / ${speed_mbps}")
    minutes=$(bc <<<"scale=0; ${seconds} / 60")
    hours=$(bc <<<"scale=0; ${minutes} / 60")

    printf "Transfer time at %s MB/s:\n" "${speed_mbps}"
    if (($(echo "${hours} >= 1" | bc -l))); then
        printf "  %s hours\n" "${hours}"
    elif (($(echo "${minutes} >= 1" | bc -l))); then
        printf "  %s minutes\n" "${minutes}"
    else
        printf "  %s seconds\n" "${seconds}"
    fi
}

## ========================================
## MAIN LOGIC 🚀
## ========================================

# main
# Parse options, dispatch to the appropriate mode, and orchestrate output.
#
# Supported modes:
#   - reverse
#   - file
#   - transfer
#   - compare
#   - scan
#   - file-csv
#   - default (bytes-only conversion)
main() {
    # Parse global flags (e.g., --si, --no-color, --help)
    while [[ "$#" -gt 0 && "$1" == -* ]]; do
        case "$1" in
        --si)
            USE_SI_UNITS=true
            shift
            ;;
        --no-color)
            USE_COLOR=false
            shift
            ;;
        --help | -h)
            display_usage
            exit 0
            ;;
        *)
            display_error "Unknown flag: $1"
            exit 1
            ;;
        esac
    done

    if [[ "$#" -eq 0 ]]; then
        display_error "No arguments provided"
        display_usage
        exit 1
    fi

    local mode="$1"

    case "${mode}" in
    reverse)
        if [[ "$#" -lt 3 ]]; then
            display_error "Reverse mode requires: value unit"
            exit 1
        fi

        local value="$2"
        local unit="$3"

        reverse_convert "${value}" "${unit}"
        ;;
    file)
        if [[ "$#" -lt 2 ]]; then
            display_error "File mode requires at least one filename"
            exit 1
        fi

        shift
        local filenames=("$@")

        if [[ "${#filenames[@]}" -eq 1 ]]; then
            process_single_file "${filenames[0]}"
        else
            process_multiple_files "${filenames[@]}"
        fi
        ;;
    transfer)
        if [[ "$#" -lt 3 ]]; then
            display_error "Transfer mode requires: bytes speed_mbps"
            exit 1
        fi

        local bytes="$2"
        local speed="$3"

        if ! is_number "${bytes}" || ! is_number "${speed}"; then
            display_error "Bytes and speed must be numeric"
            exit 1
        fi

        calculate_transfer_time "${bytes}" "${speed}"
        ;;
    compare)
        if [[ "$#" -lt 2 ]]; then
            display_error "Storage comparison mode requires: bytes"
            exit 1
        fi

        local bytes_compare="$2"

        if ! is_number "${bytes_compare}"; then
            display_error "Bytes must be a number"
            exit 1
        fi

        show_storage_comparison "${bytes_compare}"
        ;;
    scan)
        if [[ "$#" -lt 2 ]]; then
            display_error "Scan mode requires: directory"
            exit 1
        fi

        local directory="$2"

        if [[ ! -d "${directory}" ]]; then
            display_error "Not a directory: ${directory}"
            exit 1
        fi

        scan_directory "${directory}"
        ;;
    file-csv)
        if [[ "$#" -lt 3 ]]; then
            display_error "file-csv mode requires: directory output-file"
            exit 1
        fi

        local directory_csv="$2"
        local output_file="$3"

        if [[ ! -d "${directory_csv}" ]]; then
            display_error "Not a directory: ${directory_csv}"
            exit 1
        fi

        scan_directory_to_csv "${directory_csv}" "${output_file}"
        ;;
    *)
        # Default mode: treat first argument as bytes and show conversions.
        local bytes_default="$1"

        if ! is_number "${bytes_default}"; then
            display_error "Argument must be a number (bytes)"
            exit 1
        fi

        display_header
        display_conversion_table "${bytes_default}"
        display_best_representation "${bytes_default}"
        ;;
    esac
}

main "$@"
