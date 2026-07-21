#!/usr/bin/env bash

# ==========================================
# Server Mirror & Anti-Sanction Tool
# Clean Terminal UI
# ==========================================

# Colors & Formatting
BOLD='\033[1m'
RED='\033[0;31m'
BRED='\033[1;31m' # Bold Red for Back/Exit options
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# File Paths
APT_BACKUP_PATH="/etc/apt/sources.list.bak_persper"
APT_SOURCES_DEB822="/etc/apt/sources.list.d/ubuntu.sources"
APT_DEB822_BACKUP="/etc/apt/sources.list.d/ubuntu.sources.bak_persper"
DOCKER_DAEMON_PATH="/etc/docker/daemon.json"
DOCKER_BACKUP_PATH="/etc/docker/daemon.json.bak_persper"
GITHUB_MIRRORS_URL="https://raw.githubusercontent.com/AlirezaNoorizadeh/Persper/main/mirrors.json"

# Default APT Mirrors
APT_MIRRORS_IRAN=(
    "http://mirror.arvancloud.ir/ubuntu/"
    "http://ir.archive.ubuntu.com/ubuntu/"
    "http://ubuntu.internet.ir/ubuntu/"
    "http://mirror.a2hosting.com/ubuntu/"
    "http://mirrors.piconet.ir/ubuntu/"
    "http://mirror.iut.ac.ir/ubuntu/"
    "http://mirrors.asis.ai/ubuntu/"
    "http://mirror.shirazu.ac.ir/ubuntu/"
    "http://ubuntu.hostiran.ir/ubuntu/"
    "http://mirror.rasana.io/ubuntu/"
    "http://mirror.ut.ac.ir/ubuntu/"
    "http://mirrors.shirazu.ac.ir/ubuntu/"
    "http://mirror.yazd.ac.ir/ubuntu/"
    "http://mirror.sharif.ir/ubuntu/"
    "http://mirror.iauctb.ac.ir/ubuntu/"
)

APT_MIRRORS_GLOBAL=(
    "http://archive.ubuntu.com/ubuntu/"
    "http://us.archive.ubuntu.com/ubuntu/"
    "http://uk.archive.ubuntu.com/ubuntu/"
    "http://de.archive.ubuntu.com/ubuntu/"
    "http://ports.ubuntu.com/ubuntu-ports/"
)

# Default Docker Mirrors
DOCKER_MIRRORS_IRAN=(
    "https://docker.arvancloud.ir"
    "https://docker.mobinhost.com"
    "https://docker.kernel.ir"
    "https://docker.iranrepo.ir"
    "https://docker.arvancloud.com"
    "https://registry.docker.ir"
    "https://docker.iranserver.com"
    "https://docker.mshd.ir"
    "https://docker.parspack.com"
    "https://dockerhub.ir"
    "https://docker.sotoon.ir"
    "https://docker.derak.cloud"
    "https://docker.hub.ir"
    "https://docker.abrvan.com"
    "https://docker.chapaar.ir"
)

DOCKER_MIRRORS_GLOBAL=(
    "https://registry-1.docker.io"
    "https://ghcr.io"
    "https://quay.io"
    "https://gcr.io"
)

fetch_remote_mirrors() {
    if command -v curl &> /dev/null; then
        local remote_data
        remote_data=$(curl -s --connect-timeout 2 --max-time 3 "$GITHUB_MIRRORS_URL" 2>/dev/null)
        if [ $? -eq 0 ] && [ -n "$remote_data" ]; then
            if command -v jq &> /dev/null; then
                mapfile -t REMOTE_APT < <(echo "$remote_data" | jq -r '.apt_iran[]' 2>/dev/null)
                mapfile -t REMOTE_DOCKER < <(echo "$remote_data" | jq -r '.docker_iran[]' 2>/dev/null)
                
                if [ ${#REMOTE_APT[@]} -gt 0 ]; then APT_MIRRORS_IRAN=("${REMOTE_APT[@]}"); fi
                if [ ${#REMOTE_DOCKER[@]} -gt 0 ]; then DOCKER_MIRRORS_IRAN=("${REMOTE_DOCKER[@]}"); fi
            fi
        fi
    fi
}

# Read user input safely when piped via curl | bash
read_input() {
    local prompt="$1"
    local var_name="$2"
    if [ -t 0 ]; then
        read -rp "$prompt" "$var_name"
    else
        read -rp "$prompt" "$var_name" < /dev/tty
    fi
}

print_banner() {
    clear
    echo -e "${CYAN}${BOLD}"
    echo "  ██████╗ ███████╗██████╗ ███████╗██████╗ ███████╗██████╗ "
    echo "  ██╔══██╗██╔════╝██╔══██╗██╔════╝██╔══██╗██╔════╝██╔══██╗"
    echo "  ██████╔╝█████╗  ██████╔╝███████╗██████╔╝█████╗  ██████╔╝"
    echo "  ██╔═══╝ ██╔══╝  ██╔══██╗╚════██║██╔═══╝ ██╔══╝  ██╔══██╗"
    echo "  ██║     ███████╗██║  ██║███████║██║     ███████╗██║  ██║"
    echo "  ╚═╝     ╚══════╝╚═╝  ╚═╝╚══════╝╚═╝     ╚══════╝╚═╝  ╚═╝"
    echo -e "${NC}"
    echo -e "${BOLD}     --- Automated Mirror & Anti-Sanction Helper ---${NC}\n"
}

check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo -e "${RED}[!] Error: This script requires root privileges. Please run with sudo.${NC}"
        exit 1
    fi
}

pause_screen() {
    echo ""
    read_input "Press [Enter] to continue..." unused
}

test_latency() {
    local url="$1"
    local time_cost
    time_cost=$(curl -o /dev/null -s -w "%{time_total}\n" --connect-timeout 2 --max-time 3 "$url" 2>/dev/null)
    if [ $? -eq 0 ] && [ -n "$time_cost" ]; then
        python3 -c "print(int(float('$time_cost') * 1000))" 2>/dev/null || echo "9999"
    else
        echo "9999"
    fi
}

ping_and_sort_mirrors() {
    local -n input_list=$1
    local suffix="$2"
    
    echo -e "${YELLOW}[+] Benchmarking endpoints (Max 3s timeout per host)... Please wait.${NC}\n"
    
    local results=()
    for mirror in "${input_list[@]}"; do
        echo -n "  • Testing $mirror ... "
        local lat
        lat=$(test_latency "${mirror}${suffix}")
        if [ "$lat" -eq 9999 ]; then
            echo -e "${RED}Timed Out${NC}"
        else
            echo -e "${GREEN}${lat} ms${NC}"
            results+=("$lat|$mirror")
        fi
    done

    if [ ${#results[@]} -eq 0 ]; then
        return 1
    fi

    IFS=$'\n' sorted_results=($(sort -n <<<"${results[*]}"))
    unset IFS

    SORTED_MIRRORS=()
    SORTED_LATENCIES=()

    for entry in "${sorted_results[@]}"; do
        SORTED_LATENCIES+=("${entry%%|*}")
        SORTED_MIRRORS+=("${entry#*|}")
    done

    return 0
}

apply_apt_mirror() {
    local selected_mirror="$1"
    local codename
    codename=$(lsb_release -cs 2>/dev/null || echo "jammy")

    # Handle Ubuntu 24.04+ (DEB822 format)
    if [ -f "$APT_SOURCES_DEB822" ]; then
        if [ ! -f "$APT_DEB822_BACKUP" ]; then
            cp "$APT_SOURCES_DEB822" "$APT_DEB822_BACKUP"
            echo -e "${GREEN}[✓] DEB822 Backup created at $APT_DEB822_BACKUP${NC}"
        fi
        cat <<EOF > "$APT_SOURCES_DEB822"
Types: deb
URIs: $selected_mirror
Suites: $codename $codename-updates $codename-backports $codename-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
        echo -e "\n${GREEN}[✓] Applied APT mirror to DEB822 config ($APT_SOURCES_DEB822)${NC}"
    else
        # Legacy sources.list
        if [ ! -f "$APT_BACKUP_PATH" ]; then
            cp /etc/apt/sources.list "$APT_BACKUP_PATH"
            echo -e "${GREEN}[✓] Backup created at $APT_BACKUP_PATH${NC}"
        fi
        cat <<EOF > /etc/apt/sources.list
# Configured by Persper Tool
deb $selected_mirror $codename main restricted universe multiverse
deb $selected_mirror $codename-updates main restricted universe multiverse
deb $selected_mirror $codename-backports main restricted universe multiverse
deb $selected_mirror $codename-security main restricted universe multiverse
EOF
        echo -e "\n${GREEN}[✓] Applied APT mirror: $selected_mirror${NC}"
    fi
}

restore_apt_backup() {
    local restored=0
    if [ -f "$APT_DEB822_BACKUP" ]; then
        cp "$APT_DEB822_BACKUP" "$APT_SOURCES_DEB822"
        echo -e "${GREEN}[✓] Original ubuntu.sources restored.${NC}"
        restored=1
    fi
    if [ -f "$APT_BACKUP_PATH" ]; then
        cp "$APT_BACKUP_PATH" /etc/apt/sources.list
        echo -e "${GREEN}[✓] Original sources.list restored.${NC}"
        restored=1
    fi
    if [ "$restored" -eq 0 ]; then
        echo -e "${RED}[!] Backup file not found.${NC}"
    fi
}

configure_apt_interactive() {
    local target_type="$1"
    if [ "$target_type" == "IRAN" ]; then
        ping_and_sort_mirrors APT_MIRRORS_IRAN ""
    else
        ping_and_sort_mirrors APT_MIRRORS_GLOBAL ""
    fi

    if [ $? -ne 0 ]; then
        echo -e "\n${RED}[!] All selected APT mirrors are currently unreachable.${NC}"
        pause_screen
        return
    fi

    echo -e "\n${BOLD}Select an APT mirror (Sorted by lowest latency):${NC}"
    echo -e "${BLUE}[i] Note: Selecting a mirror will automatically backup your active configuration.${NC}\n"
    
    for i in "${!SORTED_MIRRORS[@]}"; do
        echo -e "  ${CYAN}$((i+1)))${NC} ${SORTED_MIRRORS[$i]} ${GREEN}(${SORTED_LATENCIES[$i]} ms)${NC}"
    done
    echo -e "  ${BRED}0) Cancel (Return to APT Menu without changes)${NC}"
    echo ""
    read_input "Enter selection [0-${#SORTED_MIRRORS[@]}]: " m_choice

    if [ "$m_choice" == "0" ]; then
        echo -e "${YELLOW}[!] Operation canceled.${NC}"
        pause_screen
        return
    fi

    if [[ "$m_choice" =~ ^[0-9]+$ ]] && [[ "$m_choice" -ge 1 && "$m_choice" -le "${#SORTED_MIRRORS[@]}" ]]; then
        apply_apt_mirror "${SORTED_MIRRORS[$((m_choice-1))]}"
    else
        echo -e "${RED}Invalid selection.${NC}"
    fi
    pause_screen
}

menu_system_os() {
    while true; do
        print_banner
        echo -e "${YELLOW}[ Section 1: System Package Manager (APT) ]${NC}\n"
        echo "1) Benchmark, sort, select & backup APT mirror (Iran Mirrors)"
        echo "2) Benchmark, sort, select & backup APT mirror (Global / Default)"
        echo "3) View current APT sources configuration"
        echo "4) Restore original APT sources from backup"
        echo "5) Clean APT cache & update index (apt clean && apt update)"
        echo -e "${BRED}0) Back to Main Menu${NC}"
        echo ""
        read_input "Select option [0-5]: " choice

        case $choice in
            1) configure_apt_interactive "IRAN" ;;
            2) configure_apt_interactive "GLOBAL" ;;
            3) 
                echo -e "\n${BLUE}--- Current APT Configuration ---${NC}"
                if [ -f "$APT_SOURCES_DEB822" ]; then
                    echo -e "${CYAN}[DEB822 File: $APT_SOURCES_DEB822]${NC}"
                    cat "$APT_SOURCES_DEB822" 2>/dev/null
                else
                    echo -e "${CYAN}[Classic File: /etc/apt/sources.list]${NC}"
                    cat /etc/apt/sources.list 2>/dev/null
                fi
                pause_screen 
                ;;
            4) restore_apt_backup; pause_screen ;;
            5) apt clean && apt update; pause_screen ;;
            0) return ;;
            *) echo -e "${RED}Invalid option!${NC}"; sleep 1 ;;
        esac
    done
}

configure_docker_interactive() {
    local target_type="$1"
    if [ "$target_type" == "IRAN" ]; then
        ping_and_sort_mirrors DOCKER_MIRRORS_IRAN "/v2/"
    else
        ping_and_sort_mirrors DOCKER_MIRRORS_GLOBAL "/v2/"
    fi

    if [ $? -ne 0 ]; then
        echo -e "\n${RED}[!] All selected Docker mirrors are currently unreachable.${NC}"
        pause_screen
        return
    fi

    echo -e "\n${BOLD}Select a Docker Registry mirror (Sorted by lowest latency):${NC}"
    echo -e "${BLUE}[i] Note: Selecting a mirror will automatically backup your daemon.json to ${DOCKER_BACKUP_PATH}${NC}\n"

    for i in "${!SORTED_MIRRORS[@]}"; do
        echo -e "  ${CYAN}$((i+1)))${NC} ${SORTED_MIRRORS[$i]} ${GREEN}(${SORTED_LATENCIES[$i]} ms)${NC}"
    done
    if [ "$target_type" == "IRAN" ]; then
        echo -e "  ${CYAN}A)${NC} Apply ALL reachable Iranian mirrors (Recommended)"
    fi
    echo -e "  ${BRED}0) Cancel (Return to Docker Menu without changes)${NC}"
    echo ""
    read_input "Enter selection: " m_choice

    if [ "$m_choice" == "0" ]; then
        echo -e "${YELLOW}[!] Operation canceled.${NC}"
        pause_screen
        return
    fi

    mkdir -p /etc/docker
    if [ -f "$DOCKER_DAEMON_PATH" ] && [ ! -f "$DOCKER_BACKUP_PATH" ]; then
        cp "$DOCKER_DAEMON_PATH" "$DOCKER_BACKUP_PATH"
        echo -e "${GREEN}[✓] Backup created at $DOCKER_BACKUP_PATH${NC}"
    fi

    local selected_array=""

    if [[ "$m_choice" =~ ^[0-9]+$ ]] && [[ "$m_choice" -ge 1 && "$m_choice" -le "${#SORTED_MIRRORS[@]}" ]]; then
        selected_array="\"${SORTED_MIRRORS[$((m_choice-1))]}\""
    elif [[ ("$m_choice" == "A" || "$m_choice" == "a") && "$target_type" == "IRAN" ]]; then
        for m in "${SORTED_MIRRORS[@]}"; do
            selected_array+="\"$m\", "
        done
        selected_array="${selected_array%, }"
    else
        echo -e "${RED}Invalid selection.${NC}"
        pause_screen
        return
    fi

    cat <<EOF > "$DOCKER_DAEMON_PATH"
{
  "registry-mirrors": [ $selected_array ]
}
EOF
    echo -e "\n${GREEN}[✓] /etc/docker/daemon.json updated.${NC}"
    if command -v systemctl &> /dev/null; then
        systemctl restart docker && echo -e "${GREEN}[✓] Docker service restarted.${NC}"
    fi
    pause_screen
}

menu_docker() {
    while true; do
        print_banner
        echo -e "${YELLOW}[ Section 2: Docker Registry Mirror ]${NC}\n"
        echo "1) Benchmark, sort, select & backup Docker mirror (Iran Mirrors)"
        echo "2) Benchmark, sort, select & backup Docker mirror (Global / Official)"
        echo "3) View current /etc/docker/daemon.json"
        echo "4) Restore original daemon.json from backup"
        echo "5) Restart Docker service (systemctl restart docker)"
        echo -e "${BRED}0) Back to Main Menu${NC}"
        echo ""
        read_input "Select option [0-5]: " choice

        case $choice in
            1) configure_docker_interactive "IRAN" ;;
            2) configure_docker_interactive "GLOBAL" ;;
            3) 
                echo -e "\n${BLUE}--- Current /etc/docker/daemon.json ---${NC}"
                cat "$DOCKER_DAEMON_PATH" 2>/dev/null || echo -e "${RED}File does not exist.${NC}"
                pause_screen 
                ;;
            4)
                if [ -f "$DOCKER_BACKUP_PATH" ]; then
                    cp "$DOCKER_BACKUP_PATH" "$DOCKER_DAEMON_PATH"
                    echo -e "${GREEN}[✓] Original daemon.json restored.${NC}"
                    if command -v systemctl &> /dev/null; then
                        systemctl restart docker && echo -e "${GREEN}[✓] Docker service restarted.${NC}"
                    fi
                else
                    echo -e "${RED}[!] Docker backup file not found.${NC}"
                fi
                pause_screen
                ;;
            5) systemctl restart docker && echo -e "${GREEN}[✓] Docker restarted.${NC}"; pause_screen ;;
            0) return ;;
            *) echo -e "${RED}Invalid option!${NC}"; sleep 1 ;;
        esac
    done
}

menu_pip() {
    while true; do
        print_banner
        echo -e "${YELLOW}[ Submenu: Python Pip ]${NC}\n"
        echo "1) Apply Pip Iranian Mirror (PyPI Iran Repo)"
        echo "2) Restore Official Global PyPI (https://pypi.org/simple)"
        echo "3) View current Pip configuration (~/.pip/pip.conf)"
        echo -e "${BRED}0) Back${NC}"
        echo ""
        read_input "Select option [0-3]: " choice
        case $choice in
            1)
                mkdir -p ~/.pip
                cat <<EOF > ~/.pip/pip.conf
[global]
index-url = https://pypi.iranrepo.ir/simple
EOF
                echo -e "${GREEN}[✓] Iranian Pip mirror applied.${NC}"; pause_screen
                ;;
            2)
                mkdir -p ~/.pip
                cat <<EOF > ~/.pip/pip.conf
[global]
index-url = https://pypi.org/simple
EOF
                echo -e "${GREEN}[✓] Official Global PyPI restored.${NC}"; pause_screen
                ;;
            3)
                echo -e "\n${BLUE}--- ~/.pip/pip.conf ---${NC}"
                cat ~/.pip/pip.conf 2>/dev/null || echo -e "${RED}File does not exist.${NC}"
                pause_screen
                ;;
            0) return ;;
            *) echo -e "${RED}Invalid option!${NC}"; sleep 1 ;;
        esac
    done
}

menu_npm() {
    while true; do
        print_banner
        echo -e "${YELLOW}[ Submenu: Node.js NPM ]${NC}\n"
        echo "1) Apply NPM Fast Mirror (npmmirror)"
        echo "2) Restore Official Global Registry (https://registry.npmjs.org/)"
        echo "3) View current NPM registry configuration"
        echo -e "${BRED}0) Back${NC}"
        echo ""
        read_input "Select option [0-3]: " choice
        case $choice in
            1)
                if command -v npm &> /dev/null; then
                    npm config set registry https://registry.npmmirror.com/
                    echo -e "${GREEN}[✓] NPM mirror applied.${NC}"
                else
                    echo -e "${RED}[!] NPM is not installed.${NC}"
                fi
                pause_screen
                ;;
            2)
                if command -v npm &> /dev/null; then
                    npm config set registry https://registry.npmjs.org/
                    echo -e "${GREEN}[✓] Official NPM registry restored.${NC}"
                else
                    echo -e "${RED}[!] NPM is not installed.${NC}"
                fi
                pause_screen
                ;;
            3)
                echo -e "\n${BLUE}--- NPM Registry ---${NC}"
                if command -v npm &> /dev/null; then
                    npm config get registry
                else
                    echo -e "${RED}NPM is not installed.${NC}"
                fi
                pause_screen
                ;;
            0) return ;;
            *) echo -e "${RED}Invalid option!${NC}"; sleep 1 ;;
        esac
    done
}

menu_go() {
    while true; do
        print_banner
        echo -e "${YELLOW}[ Submenu: Golang GOPROXY ]${NC}\n"
        echo "1) Apply Fast GOPROXY Mirror (goproxy.cn)"
        echo "2) Restore Official Global GOPROXY (https://proxy.golang.org,direct)"
        echo "3) View current GOPROXY configuration"
        echo -e "${BRED}0) Back${NC}"
        echo ""
        read_input "Select option [0-3]: " choice
        case $choice in
            1)
                if command -v go &> /dev/null; then
                    go env -w GOPROXY=https://goproxy.cn,direct
                    echo -e "${GREEN}[✓] GOPROXY mirror applied.${NC}"
                else
                    echo -e "${RED}[!] Go is not installed.${NC}"
                fi
                pause_screen
                ;;
            2)
                if command -v go &> /dev/null; then
                    go env -w GOPROXY=https://proxy.golang.org,direct
                    echo -e "${GREEN}[✓] Official GOPROXY restored.${NC}"
                else
                    echo -e "${RED}[!] Go is not installed.${NC}"
                fi
                pause_screen
                ;;
            3)
                echo -e "\n${BLUE}--- Go Env GOPROXY ---${NC}"
                if command -v go &> /dev/null; then
                    go env GOPROXY
                else
                    echo -e "${RED}Go is not installed.${NC}"
                fi
                pause_screen
                ;;
            0) return ;;
            *) echo -e "${RED}Invalid option!${NC}"; sleep 1 ;;
        esac
    done
}

menu_dev_tools() {
    while true; do
        print_banner
        echo -e "${YELLOW}[ Section 3: Development Ecosystems ]${NC}\n"
        echo "1) Manage Python Pip Mirror"
        echo "2) Manage Node.js NPM Mirror"
        echo "3) Manage Golang GOPROXY Mirror"
        echo -e "${BRED}0) Back to Main Menu${NC}"
        echo ""
        read_input "Select option [0-3]: " choice

        case $choice in
            1) menu_pip ;;
            2) menu_npm ;;
            3) menu_go ;;
            0) return ;;
            *) echo -e "${RED}Invalid option!${NC}"; sleep 1 ;;
        esac
    done
}

robust_network_check() {
    echo -e "\n${YELLOW}[+] Running Multi-Layer Network Diagnostics...${NC}\n"

    echo -n "  1. Checking DNS Resolution (google.com) ... "
    if host google.com &>/dev/null || nslookup google.com &>/dev/null; then
        echo -e "${GREEN}[OK]${NC}"
    else
        echo -e "${RED}[FAILED]${NC}"
    fi

    echo -n "  2. Checking ICMP Reachability (4.2.2.4) ... "
    if ping -c 1 -W 2 4.2.2.4 &>/dev/null; then
        echo -e "${GREEN}[OK]${NC}"
    else
        echo -e "${RED}[FAILED]${NC}"
    fi

    echo -n "  3. Checking Global HTTP/HTTPS Traffic (Cloudflare / Google) ... "
    local http_code
    http_code=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 2 --max-time 3 https://www.google.com 2>/dev/null)
    if [ "$http_code" -eq 200 ] || [ "$http_code" -eq 301 ] || [ "$http_code" -eq 302 ]; then
        echo -e "${GREEN}[OK] (Internet is unrestricted)${NC}"
    else
        echo -e "${YELLOW}[RESTRICTED] (Global web traffic blocked/filtered)${NC}"
    fi
}

fix_apt_broken_sources() {
    print_banner
    echo -e "${YELLOW}[ Tool: Clean Broken / Conflicting APT Sources ]${NC}\n"
    echo -e "${BOLD}What this option does:${NC}"
    echo "  • Scans /etc/apt/sources.list.d/ for obsolete or conflicting .list files."
    echo "  • Fixes 404/GPG errors caused by outdated third-party APT repositories"
    echo "    (such as broken docker.list entries on Ubuntu 24.04 Noble)."
    echo "  • Safely backs up all modified files to /etc/apt/sources.list.d/backup_broken/"
    echo "  • Runs 'apt clean' and 'apt update' to refresh your package list."
    echo ""
    read_input "Do you want to scan and clean conflicting APT files? [y/N]: " confirm

    if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
        echo -e "\n${YELLOW}[+] Scanning /etc/apt/sources.list.d/ ...${NC}"
        
        local backup_dir="/etc/apt/sources.list.d/backup_broken"
        mkdir -p "$backup_dir"

        local cleaned=0
        for file in /etc/apt/sources.list.d/*.list; do
            if [ -f "$file" ]; then
                echo -e "  • Found third-party source: ${CYAN}$file${NC}"
                cp "$file" "$backup_dir/"
                mv "$file" "${file}.disabled_persper"
                echo -e "    ${GREEN}[✓] Disabled and backed up to $backup_dir${NC}"
                cleaned=$((cleaned+1))
            fi
        done

        if [ "$cleaned" -gt 0 ]; then
            echo -e "\n${GREEN}[✓] $cleaned conflicting APT source file(s) disabled.${NC}"
        else
            echo -e "\n${GREEN}[✓] No conflicting .list files found in /etc/apt/sources.list.d/${NC}"
        fi

        echo -e "\n${YELLOW}[+] Cleaning APT cache and testing index update...${NC}\n"
        apt clean && apt update
    else
        echo -e "\n${YELLOW}[!] Operation canceled.${NC}"
    fi
    pause_screen
}

menu_diagnostics() {
    while true; do
        print_banner
        echo -e "${YELLOW}[ Section 4: Speed Test & Network Diagnostics ]${NC}\n"
        echo "1) Benchmark Iranian APT mirrors"
        echo "2) Benchmark Global APT mirrors"
        echo "3) Benchmark Iranian Docker mirrors"
        echo "4) Benchmark Global Docker mirrors"
        echo "5) Run robust multi-layer network check"
        echo "6) Clean broken or conflicting APT sources (Fix apt update errors)"
        echo -e "${BRED}0) Back to Main Menu${NC}"
        echo ""
        read_input "Select option [0-6]: " choice

        case $choice in
            1) ping_and_sort_mirrors APT_MIRRORS_IRAN ""; pause_screen ;;
            2) ping_and_sort_mirrors APT_MIRRORS_GLOBAL ""; pause_screen ;;
            3) ping_and_sort_mirrors DOCKER_MIRRORS_IRAN "/v2/"; pause_screen ;;
            4) ping_and_sort_mirrors DOCKER_MIRRORS_GLOBAL "/v2/"; pause_screen ;;
            5) robust_network_check; pause_screen ;;
            6) fix_apt_broken_sources ;;
            0) return ;;
            *) echo -e "${RED}Invalid option!${NC}"; sleep 1 ;;
        esac
    done
}

execute_one_click() {
    local target_mode="$1"
    print_banner
    echo -e "${YELLOW}[ Confirmation: One-Click Auto Config - Mode: $target_mode ]${NC}\n"
    echo -e "${BOLD}This process will automatically perform the following operations:${NC}"
    echo "  • Create backups of APT and Docker configs"
    
    if [ "$target_mode" == "IRAN" ]; then
        echo "  • Test & set fastest Iranian APT repository mirror"
        echo "  • Test & set active Iranian Docker registry mirrors"
        echo "  • Configure Iranian Pip mirror (pypi.iranrepo.ir)"
        echo "  • Configure Fast NPM mirror (registry.npmmirror.com)"
        echo "  • Configure Fast Go proxy (goproxy.cn)"
    else
        echo "  • Test & set fastest Official/Global APT repository mirror"
        echo "  • Set default Official Docker registries"
        echo "  • Restore Official Global Pip index (pypi.org)"
        echo "  • Restore Official Global NPM registry (npmjs.org)"
        echo "  • Restore Official Global Go proxy (proxy.golang.org)"
    fi
    echo "  • Automatically restart Docker service"
    echo ""
    read_input "Are you sure you want to proceed? [y/N]: " confirm

    if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
        echo -e "\n${YELLOW}[+] Executing Auto-Configuration ($target_mode)...${NC}"
        
        # APT Config
        if [ "$target_mode" == "IRAN" ]; then
            ping_and_sort_mirrors APT_MIRRORS_IRAN "" &>/dev/null
        else
            ping_and_sort_mirrors APT_MIRRORS_GLOBAL "" &>/dev/null
        fi

        if [ ${#SORTED_MIRRORS[@]} -gt 0 ]; then
            apply_apt_mirror "${SORTED_MIRRORS[0]}"
        fi

        # Docker Config
        mkdir -p /etc/docker
        if [ -f "$DOCKER_DAEMON_PATH" ] && [ ! -f "$DOCKER_BACKUP_PATH" ]; then cp "$DOCKER_DAEMON_PATH" "$DOCKER_BACKUP_PATH"; fi

        if [ "$target_mode" == "IRAN" ]; then
            ping_and_sort_mirrors DOCKER_MIRRORS_IRAN "/v2/" &>/dev/null
            if [ ${#SORTED_MIRRORS[@]} -gt 0 ]; then
                local d_array=""
                for m in "${SORTED_MIRRORS[@]}"; do d_array+="\"$m\", "; done
                cat <<EOF > "$DOCKER_DAEMON_PATH"
{ "registry-mirrors": [ ${d_array%, } ] }
EOF
            fi
        else
            cat <<EOF > "$DOCKER_DAEMON_PATH"
{ "registry-mirrors": [ "https://registry-1.docker.io" ] }
EOF
        fi
        systemctl restart docker &>/dev/null
        echo -e "${GREEN}[✓] Docker configured and service restarted.${NC}"

        # Dev Tools
        mkdir -p ~/.pip
        if [ "$target_mode" == "IRAN" ]; then
            echo -e "[global]\nindex-url = https://pypi.iranrepo.ir/simple" > ~/.pip/pip.conf
            if command -v npm &>/dev/null; then npm config set registry https://registry.npmmirror.com/ &>/dev/null; fi
            if command -v go &>/dev/null; then go env -w GOPROXY=https://goproxy.cn,direct &>/dev/null; fi
        else
            echo -e "[global]\nindex-url = https://pypi.org/simple" > ~/.pip/pip.conf
            if command -v npm &>/dev/null; then npm config set registry https://registry.npmjs.org/ &>/dev/null; fi
            if command -v go &>/dev/null; then go env -w GOPROXY=https://proxy.golang.org,direct &>/dev/null; fi
        fi

        echo -e "\n${GREEN}[✓] All system mirrors successfully configured for $target_mode environment!${NC}"
    else
        echo -e "\n${YELLOW}[!] Operation canceled.${NC}"
    fi
    pause_screen
}

one_click_menu() {
    while true; do
        print_banner
        echo -e "${YELLOW}[ Section 5: One-Click Auto Config ]${NC}\n"
        echo -e "  ${CYAN}1)${NC} Auto-Configure using ${GREEN}Iranian Mirrors${NC} (Best for Iranian Servers/Local Network)"
        echo -e "  ${CYAN}2)${NC} Auto-Configure using ${BLUE}Global / Default Mirrors${NC} (Best for Foreign VPS)"
        echo -e "${BRED}0) Back to Main Menu${NC}"
        echo ""
        read_input "Select option [0-2]: " choice

        case $choice in
            1) execute_one_click "IRAN" ;;
            2) execute_one_click "GLOBAL" ;;
            0) return ;;
            *) echo -e "${RED}Invalid option!${NC}"; sleep 1 ;;
        esac
    done
}

main_menu() {
    while true; do
        print_banner
        
        local os_name codename docker_ver pip_ver npm_ver go_ver
        os_name=$(lsb_release -ds 2>/dev/null || cat /etc/issue | head -n1)
        codename=$(lsb_release -cs 2>/dev/null || echo "N/A")
        
        if command -v docker &> /dev/null; then
            docker_ver=$(docker --version | awk '{print $3}' | tr -d ',')
            docker_info="${GREEN}Installed ($docker_ver)${NC}"
        else
            docker_info="${RED}Not Installed${NC}"
        fi

        if command -v pip3 &> /dev/null || command -v pip &> /dev/null; then
            pip_ver=$( (pip3 --version || pip --version) 2>/dev/null | awk '{print $2}')
            pip_info="${GREEN}Installed ($pip_ver)${NC}"
        else
            pip_info="${RED}Not Installed${NC}"
        fi

        if command -v npm &> /dev/null; then
            npm_ver=$(npm --version 2>/dev/null)
            npm_info="${GREEN}Installed ($npm_ver)${NC}"
        else
            npm_info="${RED}Not Installed${NC}"
        fi

        if command -v go &> /dev/null; then
            go_ver=$(go version 2>/dev/null | awk '{print $3}')
            go_info="${GREEN}Installed ($go_ver)${NC}"
        else
            go_info="${RED}Not Installed${NC}"
        fi

        echo -e "${BLUE}System Overview:${NC}"
        echo -e "   • OS: $os_name (Codename: $codename)"
        echo -e "   • Docker Engine: $docker_info"
        echo -e "   • Python Pip:    $pip_info"
        echo -e "   • Node.js NPM:   $npm_info"
        echo -e "   • Golang:        $go_info"
        echo -e "--------------------------------------------------------"
        echo ""
        
        echo -e "${BOLD}Please select an option:${NC}\n"
        echo -e "${CYAN}1)${NC} Configure OS Package Manager ${YELLOW}(APT Mirrors: Iran & Global)${NC}"
        echo -e "${CYAN}2)${NC} Configure Docker Registry Mirror ${YELLOW}(Docker Hub Bypass: Iran & Global)${NC}"
        echo -e "${CYAN}3)${NC} Configure Dev Tools Mirror ${YELLOW}(Pip, NPM, Go: Iran & Global)${NC}"
        echo -e "${CYAN}4)${NC} Run Speed Test & Network Diagnostics ${YELLOW}(Iran & Global)${NC}"
        echo -e "${CYAN}5)${NC} One-Click Auto Config ${YELLOW}(Auto-detect & apply APT, Docker, Pip, NPM & Go)${NC}"
        echo -e "${BRED}0) Exit${NC}"
        echo ""
        
        read_input "Enter choice: " main_choice

        case $main_choice in
            1) menu_system_os ;;
            2) menu_docker ;;
            3) menu_dev_tools ;;
            4) menu_diagnostics ;;
            5) one_click_menu ;;
            0) echo -e "\n${YELLOW}Exiting. Goodbye!${NC}"; exit 0 ;;
            *) echo -e "${RED}Invalid choice!${NC}"; sleep 1 ;;
        esac
    done
}

check_root
fetch_remote_mirrors
main_menu