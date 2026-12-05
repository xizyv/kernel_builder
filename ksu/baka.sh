#!/bin/bash
#
# BakaSU integration for non-GKI 4.14 kernels
# Updates the submodule and sets dynamic kernel name.

export maindir="$(pwd)"
export outside="${maindir}/.."
source "${outside}/env"

echo "[+] Updating BakaSU submodule..."
git submodule update --init --recursive

if [ ! -e "drivers/kernelsu/Kconfig" ]; then
    echo "[!] ERROR: Kconfig not found after submodule update!"
    exit 1
fi

KSU_ver=$(cd KernelSU && git rev-list --count HEAD 2>/dev/null || echo "unknown")
sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU${KSU_ver}\"/" "${defconfig_file}"
echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
