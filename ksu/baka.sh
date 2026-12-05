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

# Add BakaSU as submodule in drivers/kernelsu
git submodule add https://github.com/Baka-SU/BakaSU.git drivers/kernelsu

if [ $? -ne 0 ]; then
    echo "[!] ERROR: Failed to add BakaSU as submodule"
    echo "[!] Trying alternative method..."
    
    # Fallback: manual clone and init as submodule
    git clone --depth=1 https://github.com/Baka-SU/BakaSU.git drivers/kernelsu
    
    if [ $? -ne 0 ]; then
        echo "[!] ERROR: Failed to clone BakaSU"
        exit 1
    fi
    
    # Create .git file to make it look like a submodule
    cd drivers/kernelsu
    KSU_GIT_DIR="../../.git/modules/drivers/kernelsu"
    mkdir -p "$KSU_GIT_DIR"
    mv .git/* "$KSU_GIT_DIR/" 2>/dev/null || true
    rmdir .git 2>/dev/null || true
    echo "gitdir: $KSU_GIT_DIR" > .git
    cd ../..
fi

# Initialize and update submodule
git submodule update --init --recursive drivers/kernelsu 2>/dev/null || true

# Verify the kernel subdirectory exists
if [ ! -f "drivers/kernelsu/kernel/Kconfig" ]; then
    echo "[!] ERROR: Kconfig not found in drivers/kernelsu/kernel/"
    ls -la drivers/kernelsu/
    exit 1
fi

# Create symlink from drivers/kernelsu to drivers/kernelsu/kernel
# This is what setup.sh does and what the build system expects
if [ -d "drivers/kernelsu/kernel" ]; then
    # Move kernel contents up one level
    cp -a drivers/kernelsu/kernel/* drivers/kernelsu/
    rm -rf drivers/kernelsu/kernel
    echo "[+] Moved kernel code to drivers/kernelsu root"
fi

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

echo "[+] BakaSU Kconfig found successfully"

# Get BakaSU version
cd drivers/kernelsu
KSU_ver=$(git rev-list --count HEAD 2>/dev/null || echo "latest")
cd ../..

# Update LOCALVERSION in defconfig
sed -i "s/\(CONFIG_LOCALVERSION=\).*/\1\"-BakaSU-${KSU_ver}\"/" "${defconfig_file}"

echo -e "\nincludes BakaSU (non-GKI), ver ${KSU_ver}" >> banner_append
echo "[+] BakaSU integration complete"
