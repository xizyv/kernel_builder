#!/bin/bash
#
# BakaSU integration for non-GKI 4.14 kernels

export maindir="$(pwd)"
export outside="${maindir}/.."

source "${outside}/env"

echo "[+] Starting BakaSU integration..."

if ! command -v git &> /dev/null; then
    echo "[!] Git not found! Installing..."
    apt-get update && apt-get install -y git || dnf install -y git
fi

if [ ! -L "drivers/kernelsu" ]; then
    echo "[+] Cloning BakaSU repository..."
    curl -LSs "https://raw.githubusercontent.com/Baka-SU/BakaSU/main/kernel/setup.sh" | bash -s -- "$(pwd)"
    
    if [ $? -ne 0 ]; then
        echo "[!] ERROR: BakaSU setup failed!"
        exit 1
    fi
else
    echo "[+] BakaSU already integrated (symlink found), skipping clone."
fi

if [ ! -e "drivers/kernelsu/Kconfig" ]; then
    echo "[!] CRITICAL ERROR: drivers/kernelsu/Kconfig not found!"
    echo "    Symlink target: $(readlink drivers/kernelsu 2>/dev/null || echo 'N/A')"
    ls -la drivers/kernelsu 2>/dev/null || echo "    drivers/kernelsu does not exist"
    exit 1
fi

KSU_ver=$(cd drivers/kernelsu && git rev-list --count HEAD 2>/dev/null || echo "unknown")

sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU${KSU_ver}\"/" "${defconfig_file}"

echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
echo "[+] BakaSU integration complete."
