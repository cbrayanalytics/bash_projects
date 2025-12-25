#!/usr/bin/env bash

#######################################
# Welcome Banner Script
# Week 1 Portfolio Project
# 
# Author: Casey Bray 
# Date: 2025-10-23
#######################################

## Variables
USERNAME=$(whoami)
HOSTNAME=$(hostname)
HOMEDIR=$HOME
USERSHELL=$SHELL
DATE=$(date)
OSNAME=$(uname -or)

## Header
echo "╔════════════════════════════════════════════════════════════════════════════╗"
echo "║                                   Welcome!                                 ║"
echo "╚════════════════════════════════════════════════════════════════════════════╝"

## ASCII Art
echo "                                                                                "
echo " ░██       ░██            ░██                                                   "
echo "  ██       ░██            ░██                                                   "
echo "  ██  ░██  ░██  ░███████  ░██  ░███████   ░███████  ░█████████████   ░███████   "
echo "  ██ ░████ ░██ ░██    ░██ ░██ ░██    ░██ ░██    ░██ ░██   ░██   ░██ ░██    ░██  "
echo "  ██░██ ░██░██ ░█████████ ░██ ░██        ░██    ░██ ░██   ░██   ░██ ░█████████  "
echo "  ████   ░████ ░██        ░██ ░██    ░██ ░██    ░██ ░██   ░██   ░██ ░██         "
echo "  ███     ░███  ░███████  ░██  ░███████   ░███████  ░██   ░██   ░██  ░███████   "
echo "                                                                                "

## Greetings section
echo "══════════════════════════════════════════════════════════════════════════════"
echo "                               Hello, $USERNAME!                              "
echo "                         $DATE                                                "
echo "══════════════════════════════════════════════════════════════════════════════"
echo "" 

## Information Section
echo "--- System Information ---"
echo "Username       : $USERNAME"
echo "Hostname       : $HOSTNAME"
echo "Home Directory : $HOMEDIR"
echo "Shell          : $USERSHELL"
echo "OS Version     : $OSNAME"
echo ""
echo "Hope you have a great day!"
echo ""
echo "══════════════════════════════════════════════════════════════════════════════"
echo ""
                                                                              


