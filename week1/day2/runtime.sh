#!/usr/bin/env bash

#######################################
# Display Script Runtime
# Week 1 Day 2 Exercise 2
# 
# Author: Casey Bray 
# Date: 2025-10-24
#######################################

## Start time 
start=$(date +%s)

## work section
echo "Script name: $0"
echo "Process ID: $$"
echo "Performing work here..."
sleep 3

## end time and calculate total runtime
end=$(date +%s)
time_passed=$((end - start))

## Return total runtime 
echo "Work completed :)"
echo "Total runtime: $time_passed seconds"



