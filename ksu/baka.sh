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

KERNEL_ROOT="$(pwd)"
KSU_DIR="${KERNEL_ROOT}/KernelSU"
KSU_LINK="${KERNEL_ROOT}/drivers/kernelsu"

if [ ! -f "${KSU_DIR}/kernel/Kconfig" ]; then
    echo "[+] KernelSU source missing or incomplete. Cloning..."
    
    rm -rf "${KSU_LINK}" "${KSU_DIR}"
    
    git clone --depth=1 https://github.com/Baka-SU/BakaSU.git "${KSU_DIR}"
    
    if [ $? -ne 0 ]; then
        echo "[!] ERROR: Failed to clone BakaSU!"
        exit 1
    fi
    
    ln -sf "../KernelSU/kernel" "${KSU_LINK}"
    
    grep -q "kernelsu" "${KERNEL_ROOT}/drivers/Makefile" || \
        echo 'obj-$(CONFIG_KSU) += kernelsu/' >> "${KERNEL_ROOT}/drivers/Makefile"
        
    grep -q "drivers/kernelsu/Kconfig" "${KERNEL_ROOT}/drivers/Kconfig" || \
        sed -i '/endmenu/i\source "drivers/kernelsu/Kconfig"' "${KERNEL_ROOT}/drivers/Kconfig"
        
    echo "[+] BakaSU cloned and linked successfully."
else
    echo "[+] KernelSU source found. Ensuring symlink exists..."
    if [ ! -L "${KSU_LINK}" ]; then
        rm -rf "${KSU_LINK}"
        ln -sf "../KernelSU/kernel" "${KSU_LINK}"
    fi
fi

TARGET_FILE=$(realpath "${KSU_LINK}/Kconfig" 2>/dev/null)
if [ ! -f "${TARGET_FILE}" ]; then
    echo "[!] CRITICAL ERROR: Kconfig still not accessible via symlink!"
    echo "    Link: ${KSU_LINK} -> $(readlink ${KSU_LINK})"
    echo "    Resolved: ${TARGET_FILE}"
    ls -la "${KSU_DIR}/kernel/" | head -5
    exit 1
fi

KSU_ver=$(cd "${KSU_DIR}" && git rev-list --count HEAD 2>/dev/null || echo "unknown")

sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU${KSU_ver}\"/" "${defconfig_file}"

echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
echo "[+] BakaSU integration complete."
