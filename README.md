# 🪞 Persper

> **A lightweight, terminal-based Automated Mirror & Anti-Sanction Helper for Linux servers.**

<p align="center">
  <img src="https://img.shields.io/badge/PRs-Welcome-brightgreen.svg" alt="PRs Welcome">
  <img src="https://img.shields.io/badge/OS-Ubuntu%20%7C%20Debian-E95420?logo=ubuntu&logoColor=white" alt="OS Support">
  <img src="https://img.shields.io/badge/Shell-Bash-4EAA25?logo=gnu-bash&logoColor=white" alt="Bash">
  <img src="https://img.shields.io/badge/Support-Docker%20%7C%20APT-2496ED?logo=docker&logoColor=white" alt="Docker & APT">
  <a href="./LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-green.svg" alt="License">
  </a>
</p>

---

Persper simplifies package manager mirror selection, Docker registry configuration, and dev tool setup with interactive benchmarking and zero-downtime execution.

---

## 🖼️ Preview

An overview of Persper's interactive terminal user interface and its core configuration sections.

### 🌟 Main Menu & System Overview
![Main Menu](./assets/screenshot-main.jpg)

---

### ⚙️ Core Features & Configurations

| 1. OS Package Manager | 2. Docker Registry Mirror | 3. Dev Tools Mirror |
|:---:|:---:|:---:|
| ![APT Manager](./assets/screenshot-apt.jpg) | ![Docker Mirror](./assets/screenshot-docker.jpg) | ![Dev Tools](./assets/screenshot-devtools.jpg) |

| 4. Speed Test & Diagnostics | 5. One-Click Auto Config |
|:---:|:---:|
| ![Diagnostics](./assets/screenshot-diagnostics.jpg) | ![One-Click Config](./assets/screenshot-oneclick.jpg) |

---

## 🚀 Getting Started

### Single File Structure

```
persper.sh    # Standalone, zero-dependency Bash script for complete server configuration

```

## Installation

### Running the Application:

#### Option 1: One-Line Remote Execution (Recommended)

```bash
curl -sSL https://raw.githubusercontent.com/AlirezaNoorizadeh/Persper/main/persper.sh | sudo bash

```

#### Option 2: Clone & Execute Directly

```bash
git clone [https://github.com/AlirezaNoorizadeh/Persper.git](https://github.com/AlirezaNoorizadeh/Persper.git)
cd Persper
chmod +x persper.sh
sudo ./persper.sh

```

> **Note:** Root or `sudo` privileges are required to modify system configuration files (`/etc/apt/sources.list`, `/etc/docker/daemon.json`, etc.).

---

## 🌟 Core Features

### System Package Manager (APT)

* ⚡ **Latency Benchmarking** - Automatically tests HTTP response times across mirrors
* 🇮🇷 **Iranian Mirror Support** - 15+ pre-configured Iranian APT repository mirrors
* 🌐 **Global Mirror Support** - Access to official and international high-speed mirrors
- 💾 **Automatic Backups** - Creates safety backups (`sources.list.bak_persper` or `ubuntu.sources.bak_persper`) before applying changes.

### Container Engine (Docker)

* 🐋 **Docker Registry Bypass** - Overcomes Docker Hub sanctions and IP restrictions
* 📊 **Smart Multi-Mirror Config** - Apply single or all reachable mirrors concurrently
* 🔄 **Automatic Service Reload** - Auto-restarts `docker.service` upon applying configuration
* 🛡️ **Safe Restore Point** - Backs up `daemon.json` before writing new registry sources

### Development Ecosystems

* 🐍 **Python Pip** - Switch between PyPI Iran Repo and official PyPI
* 📦 **Node.js NPM** - Instant mirror switching using npmmirror or official registry
* 🐹 **Golang GOPROXY** - Easy toggle for `goproxy.cn` and official Go proxies

### One-Click Automation

* 🎯 **Environment Auto-Detect** - Auto-detect and set optimal configs for Iranian local servers or foreign VPS
* 🚀 **Zero-Prompt Execution** - Fully configures APT, Docker, Pip, NPM, and Go in a single command pass

---

## 🛠️ Technical Implementation

### Architecture

* **Self-contained** POSIX-compliant Bash script
* **Hard Timeout Guards** - 3-second hard timeout per host check to prevent execution hanging
* **Interactive TUI** - ANSI color-coded, clean terminal interface
* **Zero Heavy Dependencies** - Runs out-of-the-box on Ubuntu/Debian server environments

### Supported Repositories

* **APT**: ArvanCloud, Sharif, UT, Hostiran, IUT, and official Canonical mirrors
* **Docker**: ArvanCloud, Mobinhost, Kernel.ir, Sotoon, Derak Cloud, and official registries
* **Dev Tools**: PyPI Iran Repo, NPM Fast Mirror (npmmirror), GOPROXY.cn

### Default Configuration

* Auto-detect system OS and installed dev package versions
* Clean backup preservation
* Fast benchmark sorting (lowest ms first)

---

## 🎮 How to Use

### 1. Launch & System Overview

1. Execute `sudo ./persper.sh` in your terminal
2. View real-time system diagnostic status (OS, Docker, Pip, NPM, Go versions)

### 2. Configure APT Package Manager

3. Select Option `1` from the main menu
4. Choose Iranian or Global mirrors to start latency testing
5. Select your preferred low-ping mirror to auto-generate a fresh `sources.list`

### 3. Configure Docker Mirror

6. Select Option `2` from the main menu
7. Benchmark Docker endpoints and choose a specific mirror or option `A` to set all active mirrors

### 4. Dev Tools Mirror Setup

8. Select Option `3` to access Python Pip, Node NPM, and Golang GOPROXY submenus
9. Apply fast local mirrors or restore official global mirrors with one click

### 5. One-Click Full Server Config

10. Select Option `5` for automated batch configuration
11. Choose `Iranian Mirrors` for Iran-based servers or `Global Mirrors` for overseas VPS

---

## ⚙️ Settings Overview

### System Overview Panel

* **OS Name & Codename**: Detects distribution release (e.g., Ubuntu Jammy)
* **Engine Status**: Checks installation status of Docker, Pip, NPM, and Go

### Network Diagnostic Tools

* **DNS Check**: Verifies active host resolution (`google.com`)
* **ICMP Reachability**: Pings global gateways (`4.2.2.4`)
* **HTTP Traffic Filter Test**: Detects network restrictions or severe packet drops

---

## 📋 Supported Package Environments

### Operating Systems

- Ubuntu (18.04 LTS, 20.04 LTS, 22.04 LTS, 24.04 LTS with DEB822 support)
- Debian (10 Buster, 11 Bullseye, 12 Bookworm)

### Development Runtimes

* Python Pip / Pip3
* Node.js NPM
* Golang (`go env`)

---

## 🚦 Requirements

### System Requirements

* Linux OS (Ubuntu/Debian based)
* Root access (`sudo`)
* Basic CLI utilities: `curl`, `bash`

### Optional Utilities

* `jq` - Enables dynamic fetching of updated remote mirror lists from GitHub
* `lsb_release` - For OS codename auto-detection

---

## 🔧 Troubleshooting

### Common Issues

1. **Permission Denied** - Always run the script using `sudo ./persper.sh`
2. **Ping Benchmarks Timing Out** - Check local network interface or active firewall settings
3. **Docker Service Fails to Restart** - Verify systemd availability or check `/etc/docker/daemon.json` syntax

### Performance Tips

* Use **Option 5 (One-Click Auto Config)** on newly deployed servers to save time
* Run **Option 4 (Network Diagnostics)** if you experience unexplained download hangs

---

## 📜 License [![MIT License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

This project is licensed under the MIT License.

---

## 🙏 Credits

Thanks to:

* **ArvanCloud, Sharif University, and Iranian Mirror Providers** for hosting local public mirrors
* **Canonical & Open-Source Community** for distribution ecosystem repositories

---

> A robust, lightweight server-side assistant designed to remove network friction and simplify package mirror management with terminal elegance.