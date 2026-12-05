#!/bin/bash
#
# BakaSU integration for non-GKI 4.14 kernels
# Manual syscall hooks must already be applied in the kernel source.

export maindir="$(pwd)"
export outside="${maindir}/.."

source "${outside}/env"

# Apply BakaSU setup if not already done
if [ ! -d "drivers/kernelsu" ]; then
    echo "[+] Setting up BakaSU..."
    # Download and run setup.sh from BakaSU
    curl -LSs "https://raw.githubusercontent.com/Baka-SU/BakaSU/main/kernel/setup.sh" | bash -s -- ""
    
    # Verify setup
    if [ ! -d "drivers/kernelsu" ]; then
        echo "[!] ERROR: drivers/kernelsu not found after setup!"
        exit 1
    fi
fi

# Get BakaSU version
KSU_ver=$(cd drivers/kernelsu && git rev-list --count HEAD 2>/dev/null || echo 0)

# Update LOCALVERSION in defconfig
sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU${KSU_ver}\"/" "${defconfig_file}"

echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
