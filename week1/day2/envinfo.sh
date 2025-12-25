#!/usr/bin/env bash

#######################################
# Environment Info Script 
# Week 1 Day 2 Daily Project
# 
# Author: Casey Bray 
# Date: 2025-10-25
#######################################

## Header Section
printf "
========================================
    SYSTEM ENVIRONMENT INFORMATION
========================================
Script Name     : $0
Process ID      : $$
"

## User Information Section
printf "
--- User Information ---
Username        : $USER
Home Directory  : $HOME
Shell           : $SHELL
"

## System Information Section
printf "
--- System Information ---
Hostname        : $HOSTNAME
Working Dir     : $PWD
Terminal Type   : $TERM
Language        : $LANG
"

## Path Information Section
printf "
--- Path Information ---
PATH            : ${PATH:0:50}...
(showing first 50 chars)
"

## Footer Section
printf "
========================================
"



