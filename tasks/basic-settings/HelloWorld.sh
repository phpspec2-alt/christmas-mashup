#!/bin/bash

CYAN='\033[1;36m'
YELLOW='\033[1;33m'
WHITE='\033[1;37m'
RESET='\033[0m'

echo -e "${YELLOW}    ██████╗     ██████╗ ██╗██████╗   █████╗ ██████╗  ██████╗ ███╗   ███╗${RESET}"
echo -e "${YELLOW}    ╚════██╗    ██╔══██╗██║╚════██╗ ██╔═██║ ██╔══██╗██╔═══██╗████╗ ████║${RESET}"
echo -e "${YELLOW}     █████╔╝    ██████╔╝██║ █████╔╝ ██║ ██║ ██████╔╝██║   ██║██╔████╔██║${RESET}"
echo -e "${YELLOW}     ╚═══██╗    ██╔═══╝ ██║ ╚═══██╗███████╗ ██╔══██╗██║   ██║██║╚██╔╝██║${RESET}"
echo -e "${YELLOW}    ██████╔╝    ██║     ██║██████╔╝██╔══██║ ██████╔╝╚██████╔╝██║ ╚═╝ ██║${RESET}"
echo -e "${YELLOW}    ╚═════╝     ╚═╝     ╚═╝╚═════╝ ╚═╝  ╚═╝ ╚═════╝  ╚═════╝ ╚═╝     ╚═╝${RESET}"
echo
echo -e "${YELLOW}    ██╗  ██╗██████╗ ██╗   ██╗ ██████╗████████╗ ██████╗ ██████╗ ██╗   ██╗███╗   ███╗${RESET}"
echo -e "${YELLOW}    ╚██╗██╔╝██╔══██╗██║  ███║██╔════╝╚══██╔══╝██╔═══██╗██╔══██╗██║  ███║████╗ ████║${RESET}"
echo -e "${YELLOW}     ╚███╔╝ ██████╔╝██║ ████║██║        ██║   ██║   ██║██████╔╝██║ ████║██╔████╔██║${RESET}"
echo -e "${YELLOW}     ██╔██╗ ██╔═══╝ ████╔═██║██║        ██║   ██║   ██║██╔══██╗████╔═██║██║╚██╔╝██║${RESET}"
echo -e "${YELLOW}    ██╔╝ ██╗██║     ███╔╝ ██║╚██████╗   ██║   ╚██████╔╝██████╔╝███╔╝ ██║██║ ╚═╝ ██║${RESET}"
echo -e "${YELLOW}    ╚═╝  ╚═╝╚═╝     ╚══╝  ╚═╝ ╚═════╝   ╚═╝    ╚═════╝ ╚═════╝ ╚══╝  ╚═╝╚═╝     ╚═╝${RESET}"

LAB_IP=$(ip -4 -br addr show eth1 2>/dev/null | awk '{print $3}' | cut -d/ -f1)
[ -z "$LAB_IP" ] && LAB_IP=$(hostname -I | awk '{print $1}')

echo
echo -e "  ${CYAN}OS:${RESET}       ${WHITE}$(grep PRETTY_NAME /etc/os-release | cut -d= -f2- | tr -d '"')${RESET}"
echo -e "  ${CYAN}Kernel:${RESET}   ${WHITE}$(uname -r)${RESET}"
echo -e "  ${CYAN}Hostname:${RESET} ${WHITE}$(hostname)${RESET}"
echo -e "  ${CYAN}IP:${RESET}       ${WHITE}${LAB_IP}${RESET}"
echo -e "  ${CYAN}Uptime:${RESET}   ${WHITE}$(uptime -p)${RESET}"
echo
