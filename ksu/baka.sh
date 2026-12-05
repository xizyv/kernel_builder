#!/bin/bash
#
# BakaSU integration for non-GKI 4.14 kernels

export maindir="$(pwd)"
export outside="${maindir}/.."

source "${outside}/env"

echo "[+] Current directory: $(pwd)"
echo "[+] Checking for BakaSU..."

if [ ! -e "drivers/kernelsu" ]; then
    echo "[+] Setting up BakaSU via setup.sh..."

    curl -LSs "https://raw.githubusercontent.com/Baka-SU/BakaSU/main/kernel/setup.sh" | bash -s -- ""
    
    echo "[+] Setup completed. Checking result..."
    echo "[+] Contents of drivers/:"
    ls -la drivers/ | grep -i ksu || echo "  No KSU entries found"

    if [ ! -e "drivers/kernelsu" ]; then
        echo "[!] ERROR: drivers/kernelsu not found after setup!"
        echo "[!] Checking if KernelSU was cloned to root..."
        ls -la | grep -i kernelsu || echo "  No KernelSU in root"

        if [ -d "KernelSU/kernel" ]; then
            echo "[+] Found KernelSU/kernel in root, creating symlink..."
            ln -sf "../KernelSU/kernel" "drivers/kernelsu"
            echo "[+] Symlink created manually"
        else
            echo "[!] Cannot find KernelSU anywhere. Exiting."
            exit 1
        fi
    fi
else
    echo "[+] BakaSU already present in drivers/kernelsu"
fi

if [ ! -e "drivers/kernelsu/Kconfig" ]; then
    echo "[!] ERROR: Kconfig not found at drivers/kernelsu/Kconfig"
    echo "[!] drivers/kernelsu is: $(ls -ld drivers/kernelsu 2>/dev/null || echo 'NOT FOUND')"
    if [ -L "drivers/kernelsu" ]; then
        echo "[!] Symlink target: $(readlink -f drivers/kernelsu)"
        echo "[!] Target exists: $([ -e "$(readlink -f drivers/kernelsu)" ] && echo YES || echo NO)"
    fi
    exit 1
fi

echo "[+] BakaSU Kconfig found successfully"

KSU_ver=$(cd drivers/kernelsu && git rev-list --count HEAD 2>/dev/null || echo 0)

sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU${KSU_ver}\"/" "${defconfig_file}"

echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
echo "[+] BakaSU integration complete"
