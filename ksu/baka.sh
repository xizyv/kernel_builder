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

# Remove from Makefile/Kconfig if previously added
sed -i '/kernelsu/d' drivers/Makefile 2>/dev/null || true
sed -i '/drivers\/kernelsu\/Kconfig/d' drivers/Kconfig 2>/dev/null || true

# Apply BakaSU setup as git submodule
echo "[+] Setting up BakaSU as git submodule..."

# Initialize git if not already a repo
if [ ! -d ".git" ]; then
    echo "[!] ERROR: Kernel source is not a git repository"
    exit 1
fi

# Try to add as proper submodule first
if git submodule add https://github.com/Baka-SU/BakaSU.git drivers/kernelsu 2>/dev/null; then
    echo "[+] BakaSU added as git submodule successfully"
    
    # Initialize and update
    git submodule update --init --recursive drivers/kernelsu 2>/dev/null || true
else
    echo "[!] Failed to add as submodule, trying manual method..."
    
    # Clone with full git history
    git clone https://github.com/Baka-SU/BakaSU.git drivers/kernelsu
    
    if [ $? -ne 0 ]; then
        echo "[!] ERROR: Failed to clone BakaSU"
        exit 1
    fi
    
    # The cloned directory already has .git, so it should pass the check
    echo "[+] BakaSU cloned with git history preserved"
fi

# Verify the kernel subdirectory exists
if [ ! -f "drivers/kernelsu/kernel/Kconfig" ]; then
    echo "[!] ERROR: Kconfig not found in drivers/kernelsu/kernel/"
    ls -la drivers/kernelsu/
    exit 1
fi

# Create symlink from drivers/kernelsu to drivers/kernelsu/kernel
# This is what the build system expects
cd drivers/kernelsu
if [ -d "kernel" ]; then
    # Move all kernel contents to parent directory
    cp -a kernel/* .
    cp -a kernel/.* . 2>/dev/null || true
    rm -rf kernel
    echo "[+] Moved kernel code to drivers/kernelsu root"
fi
cd ..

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
    echo "[!] Contents of drivers/kernelsu:"
    ls -la drivers/kernelsu/ 2>/dev/null || echo "  Directory doesn't exist or is empty"
    exit 1
fi

# Check if .git exists (required by Kbuild)
if [ ! -d "drivers/kernelsu/.git" ] && [ ! -f "drivers/kernelsu/.git" ]; then
    echo "[!] WARNING: No .git found in drivers/kernelsu"
    echo "[!] Kbuild may complain about missing submodule"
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
