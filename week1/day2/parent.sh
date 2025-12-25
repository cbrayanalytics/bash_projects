#!/usr/bin/env bash

#######################################
# Parent script
# Week 1 Day 2 Exercise 3
# 
# Author: Casey Bray 
# Date: 2025-10-24
#######################################

## Variables
regular_var="Hello"
export EXPORTED_VAR="world"

echo ""
echo "=== In Parent.sh ==="
echo "Regular var: $regular_var"
echo "Exported var: $EXPORTED_VAR"
echo ""

echo "=== Calling child.sh ==="
./child.sh
echo ""

function test_variables {
  local function_var="accessible"
  echo "Global var inside function: $function_var"
}

echo "=== Back in parent.sh ==="
echo "Testing function scope..."
test_variables
echo "Local var outside function: $function_var"


 


