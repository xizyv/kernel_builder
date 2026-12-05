#!/bin/bash
#
# BakaSU integration for non-GKI 4.14 kernels

export maindir="$(pwd)"
export outside="${maindir}/.."

source "${outside}/env"

echo "[+] Current directory: $(pwd)"
echo "[+] Checking for BakaSU..."

# Clean up any existing broken state
if [ -e "drivers/kernelsu" ] || [ -L "drivers/kernelsu" ]; then
    echo "[+] Removing existing drivers/kernelsu..."
    rm -rf drivers/kernelsu
fi

# Apply BakaSU setup if not already done
if [ ! -e "drivers/kernelsu" ]; then
    echo "[+] Setting up BakaSU manually..."
    
    # Clone BakaSU to a temporary location first
    TEMP_KSU="BakaSU_temp"
    if [ -d "$TEMP_KSU" ]; then
        rm -rf "$TEMP_KSU"
    fi
    
    echo "[+] Cloning BakaSU..."
    git clone --depth=1 https://github.com/Baka-SU/BakaSU.git "$TEMP_KSU"
    
    if [ $? -ne 0 ]; then
        echo "[!] ERROR: Failed to clone BakaSU"
        exit 1
    fi
    
    # Verify the kernel subdirectory exists
    if [ ! -f "$TEMP_KSU/kernel/Kconfig" ]; then
        echo "[!] ERROR: Kconfig not found in $TEMP_KSU/kernel/"
        ls -la "$TEMP_KSU/"
        exit 1
    fi
    
    # Move kernel code to drivers/kernelsu
    mv "$TEMP_KSU/kernel" drivers/kernelsu
    rm -rf "$TEMP_KSU"
    
    echo "[+] BakaSU kernel code placed in drivers/kernelsu"
    
    # Add to Makefile if not already present
    if ! grep -q "kernelsu" drivers/Makefile; then
        echo "" >> drivers/Makefile
        echo "obj-\$(CONFIG_KSU) += kernelsu/" >> drivers/Makefile
        echo "[+] Modified drivers/Makefile"
    fi
    
    # Add to Kconfig if not already present  
    if ! grep -q "drivers/kernelsu/Kconfig" drivers/Kconfig; then
        sed -i '/endmenu/i\source "drivers/kernelsu/Kconfig"' drivers/Kconfig
        echo "[+] Modified drivers/Kconfig"
    fi
    
else
    echo "[+] BakaSU already present in drivers/kernelsu"
fi

# Final verification
if [ ! -f "drivers/kernelsu/Kconfig" ]; then
    echo "[!] ERROR: Kconfig not found at drivers/kernelsu/Kconfig"
    echo "[!] Contents of drivers/kernelsu:"
    ls -la drivers/kernelsu/ 2>/dev/null || echo "  Directory doesn't exist or is empty"
    exit 1
fi

echo "[+] BakaSU Kconfig found successfully"

# Get BakaSU version - use parent repo since we moved only kernel/ subdir
KSU_ver=$(cd .. && ls -d BakaSU_temp 2>/dev/null && cd BakaSU_temp && git rev-list --count HEAD 2>/dev/null || echo "unknown")
if [ "$KSU_ver" = "unknown" ]; then
    # Try to get version from the cloned repo before cleanup
    KSU_ver="latest"
fi

# Update LOCALVERSION in defconfig
sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU-${KSU_ver}\"/" "${defconfig_file}"

echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
echo "[+] BakaSU integration complete"
