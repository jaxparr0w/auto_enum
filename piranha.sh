#!/bin/bash
# Piranha :: Initial Enumeration Script
# Author :: jaxparr0w
# v2.1 :: 2026-12-11
# Dependencies: nmap, searchsploit, enum4linux, smbmap, curl, nikto,
#               gobuster (v3+), snmpwalk, zenity (optional, for a desktop popup)
# Basically an updated rolling Kali image

if [[ $# -ne 1 || -z "$1" ]]; then
    echo "Usage: $0 <target IP>"
    exit 1
fi

TARGET="$1"
WORDLIST="/usr/share/dirbuster/wordlists/directory-list-lowercase-2.3-medium.txt"

echo "                                                              "
echo "  ██▓███   ██▓ ██▀███   ▄▄▄       ███▄    █  ██░ ██  ▄▄▄      "
echo " ▓██░  ██▒▓██▒▓██ ▒ ██▒▒████▄     ██ ▀█   █ ▓██░ ██▒▒████▄    "
echo " ▓██░ ██▓▒▒██▒▓██ ░▄█ ▒▒██  ▀█▄  ▓██  ▀█ ██▒▒██▀▀██░▒██  ▀█▄  "
echo " ▒██▄█▓▒ ▒░██░▒██▀▀█▄  ░██▄▄▄▄██ ▓██▒  ▐▌██▒░▓█ ░██ ░██▄▄▄▄██ "
echo " ▒██▒ ░  ░░██░░██▓ ▒██▒ ▓█   ▓██▒▒██░   ▓██░░▓█▒░██▓ ▓█   ▓██▒"
echo " ▒▓▒░ ░  ░░▓  ░ ▒▓ ░▒▓░ ▒▒   ▓▒█░░ ▒░   ▒ ▒  ▒ ░░▒░▒ ▒▒   ▓▒█░"
echo " ░▒ ░      ▒ ░  ░▒ ░ ▒░  ▒   ▒▒ ░░ ░░   ░ ▒░ ▒ ░▒░ ░  ▒   ▒▒ ░"
echo " ░░        ▒ ░  ░░   ░   ░   ▒      ░   ░ ░  ░  ░░ ░  ░   ▒   "
echo "           ░     ░           ░  ░         ░  ░  ░  ░      ░  ░"

echo "▓█  ▒  ░   Enumerating the target, one byte at a time  ░  ▒ █▓"
echo "██  ▒  ░   TARGET : $TARGET "

log() {
    echo "▓█ $*" >> plog
}

# True if the given TCP port is open in intense.gnmap.
# Matches the exact port number, so 80 does not match 8080.
port_open() {
    grep -qE "(Ports: |, )$1/open/tcp" intense.gnmap
}

# curl a page and its robots.txt. Verbose output (headers) goes into the files too.
# $1 = base URL, $2 = file prefix
web_curl() {
    log "Curl site and robots on $1..."
    curl -s -v -k "$1" > "${2}sitecurl" 2>&1
    curl -s -v -k "$1/robots.txt" > "${2}robots.txt" 2>&1
    log "[x] Curl complete"
}

# nikto + gobuster against a base URL. $1 = base URL, $2 = file suffix
web_scan() {
    log "HTTP Found on $1, Running Nikto & GoBuster..."
    nikto -h "$1" | tee "niktoscan$2"
    gobuster dir -k -w "$WORDLIST" -u "$1" -o "gobustlist$2.txt"
    log "[x] Nikto & GoBuster complete on $1"
}

echo " "
log "Running Intense scan..."
echo " "
# Run Intense scan
nmap -v -A -oA intense "$TARGET"
log "[x] Intense scan complete"

if [[ ! -f intense.gnmap ]]; then
    log "Intense scan produced no output, stopping"
    echo "Intense scan produced no output (is nmap installed, are you root?)"
    exit 1
fi

echo " "
log "Running Vuln scan..."
echo " "
# Run Vuln scan
nmap -v -sC -sV --script='*vuln*' -oA vuln "$TARGET"
log "[x] Vuln scan complete"

echo " "
log "Running Searchsploit..."
echo " "
# Check sploitsearch
searchsploit --nmap intense.xml | tee sploitlist
log "[x] Searchsploit Complete"

# If NetBIOS (139) or SMB (445) is open, run enum4linux once
if port_open 139 || port_open 445; then
    log "NetBIOS/SMB Found Running Enum4Linux..."
    enum4linux -a "$TARGET" | tee enum4linuxscan
    log "[x] Enum4Linux complete"
fi
if port_open 445; then
    log "SMB Found Running SMBMap"
    smbmap -H "$TARGET" -L | tee smbmap_shares
    smbmap -H "$TARGET" -R | tee smbmap_rcrsv
    log "[x] SMBMAP Complete"
fi

# Web ports: curl, nikto and gobuster
if port_open 80; then
    web_curl "http://$TARGET" ""
    web_scan "http://$TARGET" ""
fi
if port_open 8080; then
    web_curl "http://$TARGET:8080" "8080"
    web_scan "http://$TARGET:8080" "_8080"
fi
if port_open 443; then
    web_curl "https://$TARGET" "443"
    web_scan "https://$TARGET" "_443"
fi

if grep -qE "(Ports: |, )161/open" intense.gnmap; then
    log "SNMP Found, Running Snmpwalk on Windows MIBs..."
    snmpwalk -c public -v1 "$TARGET" 1.3.6.1.4.1.77.1.2.25 >> snmpenum
    snmpwalk -c public -v1 "$TARGET" 1.3.6.1.2.1.25.4.2.1.2 >> snmpenum
    snmpwalk -c public -v1 "$TARGET" 1.3.6.1.2.1.6.13.1.3 >> snmpenum
    log "[x] SNMPWalk complete"
fi

#TODO :: Add FTP Brute force
#if port_open 21; then
#    variable=$(zenity --entry --text="FTP found. Do you want to brute force (yes or no)?")
#    if [ "$variable" == "yes" ]; then
#        : # do some ftp brute here
#    fi
#fi

echo " "
log "Running full TCP scan..."
echo " "
# Run full TCP scan
nmap -v -p 1-65535 -T4 -sT -oA fullTCP "$TARGET"
if command -v zenity >/dev/null 2>&1 && [[ -n "$DISPLAY" ]]; then
    zenity --info --text="$TARGET Full TCP Scan Complete" &
fi
log "[x] Full TCP scan complete"

echo " "
log "Running Full UDP scan..."
echo " "
# Run full UDP scan
nmap -v -sU -p 1-65535 -T3 -oA fullUDP "$TARGET"
log "[x] Full UDP scan complete"
