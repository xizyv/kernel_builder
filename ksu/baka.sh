#!/bin/bash
#
# BakaSU integration for non-GKI 4.14 kernels

export maindir="$(pwd)"
export outside="${maindir}/.."

source "${outside}/env"

echo "[+] Current directory: $(pwd)"
echo "[+] Checking for BakaSU..."

if [ ! -e "drivers/kernelsu" ]; then
    echo "[+] Setting up BakaSU manually..."

    if [ ! -d "drivers/kernelsu" ]; then
        echo "[+] Cloning BakaSU to drivers/kernelsu..."
        git clone --depth=1 https://github.com/Baka-SU/BakaSU.git drivers/kernelsu
        
        if [ $? -ne 0 ]; then
            echo "[!] ERROR: Failed to clone BakaSU"
            exit 1
        fi
    fi

    if [ ! -f "drivers/kernelsu/kernel/Kconfig" ]; then
        echo "[!] ERROR: Kconfig not found in drivers/kernelsu/kernel/"
        ls -la drivers/kernelsu/
        exit 1
    fi
    
    if [ -d "drivers/kernelsu/kernel" ] && [ ! -L "drivers/kernelsu.tmp" ]; then
        mv drivers/kernelsu drivers/kernelsu.bak
        ln -sf kernelsu.bak/kernel drivers/kernelsu
        echo "[+] Symlink created: drivers/kernelsu -> kernelsu.bak/kernel"
    fi

    if ! grep -q "kernelsu" drivers/Makefile; then
        echo "" >> drivers/Makefile
        echo "obj-\$(CONFIG_KSU) += kernelsu/" >> drivers/Makefile
        echo "[+] Modified drivers/Makefile"
    fi

    if ! grep -q "drivers/kernelsu/Kconfig" drivers/Kconfig; then
        sed -i '/endmenu/i\source "drivers/kernelsu/Kconfig"' drivers/Kconfig
        echo "[+] Modified drivers/Kconfig"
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
