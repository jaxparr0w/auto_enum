
PIRANHA.sh

A tool that performs initial enumeration of a target to assist in pentesting. Nothing fancy, just helps with my workflow.
Requires the tools listed below installed, all default on Rolling Kali Linux.

![My image](https://github.com/jaxparr0w/auto_enum/blob/master/piranha.JPG)

Usage: `./piranha.sh <target IP>`

Run it from an empty working directory: every report is written to the current directory. Run as root so nmap can do OS detection and UDP scans.

First Stage: Runs an initial nmap intense scan "-A" in all formats (OS detection, version detection, script scanning, and traceroute), then an nmap vuln script scan and searchsploit against the results.

Second Stage: Checks `intense.gnmap` for open TCP ports and runs other enumeration tools based on what it finds, producing plaintext reports.

Third Stage: Full TCP and full UDP port scans. A desktop popup (zenity) announces when the full TCP scan is done, if a display is available.

Current tools incorporated and the port that triggers each one. Reports are automatically generated, and tools run on screen as well:

| Tool | Port Trigger | Output Report |
|------------| ------------| -----------|
| nmap intense scan | * | intense.(nmap,gnmap,xml) |
| nmap vuln scripts | * | vuln.(nmap,gnmap,xml) |
| searchsploit | nmap report | sploitlist |
| enum4linux | 139, 445 | enum4linuxscan |
| SMBMap | 445 | smbmap_shares, smbmap_rcrsv |
| curl (site + robots.txt) | 80, 8080, 443 | sitecurl, robots.txt (prefixed 8080 / 443 for those ports) |
| nikto | 80, 8080, 443 | niktoscan, niktoscan_8080, niktoscan_443 |
| gobuster | 80, 8080, 443 | gobustlist.txt, gobustlist_8080.txt, gobustlist_443.txt |
| snmpwalk | 161 | snmpenum |
| nmap full TCP scan | * | fullTCP.(all formats) |
| nmap full UDP scan | * | fullUDP.(all formats) |

Dependencies: nmap, searchsploit, enum4linux, smbmap, curl, nikto, gobuster (v3 or later), snmpwalk, and optionally zenity. gobuster uses the dirbuster wordlist at `/usr/share/dirbuster/wordlists/directory-list-lowercase-2.3-medium.txt`.

Produces a log `plog` that shows the status of each tool being run. Currently a serial process that runs each tool one at a time; the plan is to parallelize in the future.

#jaxparr0w
https://twitter.com/subnetbot
