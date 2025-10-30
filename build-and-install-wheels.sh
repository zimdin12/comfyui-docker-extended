#!/bin/bash
# Build and Install Hunyuan3D Wheels
# This script builds wheels in a compatible environment and installs them in ComfyUI

set -e

echo "=================================================="
echo "Hunyuan3D Wheel Builder"
echo "=================================================="
echo ""

# Step 1: Build the wheels
echo "Step 1: Building wheels in Ubuntu 24.04 environment..."
echo "This may take 10-15 minutes on first run..."
echo ""

docker-compose --profile build run --rm wheel-builder

if [ $? -ne 0 ]; then
    echo "❌ Wheel build failed!"
    exit 1
fi

echo ""
echo "✓ Wheels built successfully!"
echo ""

# Step 2: List the wheels
echo "Step 2: Checking built wheels..."
WHEEL_FILE=$(docker run --rm -v builder-cache:/build_workspace alpine ls /build_workspace/wheels | grep "custom_rasterizer.*\.whl" | head -n 1)

if [ -z "$WHEEL_FILE" ]; then
    echo "❌ No wheel file found!"
    exit 1
fi

echo "Found wheel: $WHEEL_FILE"
echo ""

# Step 3: Install in ComfyUI container
echo "Step 3: Installing wheel in ComfyUI container..."
echo ""

# Check if comfyui container is running
if ! docker ps | grep -q comfyui; then
    echo "⚠️  ComfyUI container is not running. Starting it..."
    docker-compose up -d comfyui
    sleep 5
fi

# Install the wheel
docker exec comfyui bash -c "
    pip install /build_workspace/wheels/$WHEEL_FILE --break-system-packages --force-reinstall
"

if [ $? -eq 0 ]; then
    echo ""
    echo "=================================================="
    echo "✓ Installation Complete!"
    echo "=================================================="
    echo ""
    echo "Wheel file: $WHEEL_FILE"
    echo ""
    echo "Next steps:"
    echo "1. Restart ComfyUI: docker restart comfyui"
    echo "2. Wait ~30 seconds for ComfyUI to start"
    echo "3. Check at http://localhost:8188"
    echo ""
    echo "To verify installation:"
    echo "  docker exec comfyui python3 -c 'import custom_rasterizer_kernel; print(\"✓ Module loaded!\")'"
else
    echo ""
    echo "❌ Installation failed!"
    echo "Check the error messages above."
    exit 1
fi
