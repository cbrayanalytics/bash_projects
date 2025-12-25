#!/usr/bin/env bash

##################################
# Logic Functions
##################################

arg_count="$#"
path="$1"

if [[ "${arg_count}" -ne 1 ]]; then
  printf "✗ Error: Exactly one argument (a full path) is required\n"
  printf "Usage: ./path_parser.sh <full_file_path>\n"
  exit 1
fi

if [[ "${path}" == "" ]] || ! [[ "${path}" =~ "/" ]]; then
  printf "✗ Error: Argument does not appear to be a valid path\n"
  exit 1
fi

if [[ "${path}" =~ "/" ]]; then
  directory="${path%/*}"
else
  directory="."
fi

filename="${path##*/}"

if [[ "${filename}" =~ "." ]]; then
  basename="${filename%.*}"
else
  basename="${filename}"
fi

if [[ "${filename}" =~ "." ]]; then
  last_extension="${filename##*.}"
else
  last_extension=""
fi

if [[ "${filename}" =~ "." ]]; then
  extension="${filename#*.}"

  if [[ "${filename}" == *.*.* ]]; then
    extension="${filename#*.}"
  else
    last_extension="${extension}"
  fi
else
  extension=""
fi

cat <<EOF
Full path:      "${path}"
Directory:      "${directory}"
Filename:       "${filename}"
Base name:      "${basename}"
Extension:      "${extension}"
Last extension: "${last_extension}"
EOF
