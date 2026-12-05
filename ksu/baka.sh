#!/bin/bash
#
# BakaSU integration for non-GKI 4.14 kernels

export maindir="$(pwd)"
export outside="${maindir}/.."

source "${outside}/env"

echo "[+] Current directory: $(pwd)"

# Check if already integrated
if [ -f "drivers/kernelsu/Kconfig" ] && grep -q "BakaSU" drivers/kernelsu/Kconfig 2>/dev/null; then
    echo "[+] BakaSU already integrated"
    cd drivers/kernelsu
    KSU_ver=$(git rev-list --count HEAD 2>/dev/null || echo "latest")
    cd ../..
    sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU-${KSU_ver}\"/" "${defconfig_file}"
    echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
    exit 0
fi

# Clean up
rm -rf drivers/kernelsu 2>/dev/null || true

echo "[+] Cloning BakaSU..."
git clone https://github.com/Baka-SU/BakaSU.git drivers/kernelsu || exit 1

# Move kernel code to root
cd drivers/kernelsu
if [ -d "kernel" ]; then
    cp -a kernel/* .
    cp -a kernel/.* . 2>/dev/null || true
    rm -rf kernel
fi
cd ../..

# Patch Kbuild to remove submodule check
echo "[+] Patching Kbuild to allow non-submodule build..."
if [ -f "drivers/kernelsu/Kbuild" ]; then
    # Comment out or remove the submodule check (around line 71)
    sed -i '71s/.*/# Submodule check disabled for manual integration/' drivers/kernelsu/Kbuild
    sed -i '72s/.*/# Original: You should use BakaSU as a git submodule instead of copying code directly./' drivers/kernelsu/Kbuild
    echo "[+] Kbuild patched"
else
    echo "[!] WARNING: Kbuild not found, may fail later"
fi

# Add to Makefile
if ! grep -q "kernelsu" drivers/Makefile 2>/dev/null; then
    echo "" >> drivers/Makefile
    echo "obj-\$(CONFIG_KSU) += kernelsu/" >> drivers/Makefile
fi

# Add to Kconfig  
if ! grep -q "drivers/kernelsu/Kconfig" drivers/Kconfig 2>/dev/null; then
    sed -i '/endmenu/i\source "drivers/kernelsu/Kconfig"' drivers/Kconfig
fi

# Get version
cd drivers/kernelsu
KSU_ver=$(git rev-list --count HEAD 2>/dev/null || echo "latest")
cd ../..

sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU-${KSU_ver}\"/" "${defconfig_file}"
echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append

echo "[+] BakaSU integration complete"
