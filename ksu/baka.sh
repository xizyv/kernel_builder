#!/bin/bash
#
# BakaSU integration for non-GKI 4.14 kernels

export maindir="$(pwd)"
export outside="${maindir}/.."

source "${outside}/env"

echo "[+] Current directory: $(pwd)"
echo "[+] Checking for BakaSU..."

# Check if drivers/kernelsu already exists and has Kconfig
if [ -f "drivers/kernelsu/Kconfig" ]; then
    echo "[+] BakaSU already integrated in drivers/kernelsu"
    
    # Get version
    cd drivers/kernelsu
    KSU_ver=$(git rev-list --count HEAD 2>/dev/null || echo "latest")
    cd ../..
    
    # Update LOCALVERSION
    sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU-${KSU_ver}\"/" "${defconfig_file}"
    echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
    echo "[+] BakaSU integration complete"
    exit 0
fi

# Clean up any existing broken state
if [ -e "drivers/kernelsu" ] || [ -L "drivers/kernelsu" ]; then
    echo "[+] Removing existing drivers/kernelsu..."
    rm -rf drivers/kernelsu
fi

# Verify that drivers/Makefile and drivers/Kconfig exist
if [ ! -f "drivers/Makefile" ]; then
    echo "[!] ERROR: drivers/Makefile not found!"
    echo "[!] Current directory contents:"
    ls -la
    exit 1
fi

if [ ! -f "drivers/Kconfig" ]; then
    echo "[!] ERROR: drivers/Kconfig not found!"
    echo "[!] Contents of drivers/:"
    ls drivers/ | head -20
    exit 1
fi

echo "[+] Setting up BakaSU..."

# Clone BakaSU with git history
git clone https://github.com/Baka-SU/BakaSU.git drivers/kernelsu

if [ $? -ne 0 ]; then
    echo "[!] ERROR: Failed to clone BakaSU"
    exit 1
fi

# Verify the kernel subdirectory exists
if [ ! -f "drivers/kernelsu/kernel/Kconfig" ]; then
    echo "[!] ERROR: Kconfig not found in drivers/kernelsu/kernel/"
    ls -la drivers/kernelsu/
    exit 1
fi

# Move kernel code to drivers/kernelsu root
cd drivers/kernelsu
cp -a kernel/* .
cp -a kernel/.* . 2>/dev/null || true
rm -rf kernel
cd ../..

echo "[+] Moved kernel code to drivers/kernelsu root"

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

# Final verification
if [ ! -f "drivers/kernelsu/Kconfig" ]; then
    echo "[!] ERROR: Kconfig not found at drivers/kernelsu/Kconfig"
    ls -la drivers/kernelsu/
    exit 1
fi

echo "[+] BakaSU Kconfig found successfully"

# Get BakaSU version
cd drivers/kernelsu
KSU_ver=$(git rev-list --count HEAD 2>/dev/null || echo "latest")
cd ../..

# Update LOCALVERSION in defconfig
sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU-${KSU_ver}\"/" "${defconfig_file}"

echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
echo "[+] BakaSU integration complete"
