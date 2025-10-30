#!/bin/bash
set -e

cd /build_workspace

echo "=================================================="
echo "Building Hunyuan3D Wheels (Ubuntu 24.04)"
echo "=================================================="
echo ""
echo "System Info:"
echo "  OS: $(cat /etc/os-release | grep PRETTY_NAME | cut -d'"' -f2)"
echo "  GCC: $(gcc --version | head -n1)"
echo "  glibc: $(ldd --version | head -n1)"
echo "  Python: $(python3 --version)"
echo "  CUDA: $(nvcc --version | grep release)"
echo ""

# Clone the repository if not already present
if [ ! -d "ComfyUI-Hunyuan3d-2-1" ]; then
    echo "Cloning Hunyuan3D repository..."
    git clone https://github.com/visualbruno/ComfyUI-Hunyuan3d-2-1.git
fi

cd ComfyUI-Hunyuan3d-2-1/hy3dpaint/custom_rasterizer

# Backup original setup.py
cp setup.py setup.py.original 2>/dev/null || true

# Create simple, clean setup.py for Ubuntu 24.04
cat > setup.py << 'SETUP_EOF'
from setuptools import setup, find_packages
from torch.utils.cpp_extension import BuildExtension, CUDAExtension
import os

# Set CUDA architecture
os.environ['TORCH_CUDA_ARCH_LIST'] = '8.9'
os.environ['TORCH_CUDA_VERSION_CHECK'] = '0'

# Simple, clean compilation flags
extra_compile_args = {
    'cxx': [
        '-std=c++17',
        '-O3',
    ],
    'nvcc': [
        '-std=c++17',
        '--expt-relaxed-constexpr',
        '--expt-extended-lambda',
        '--use_fast_math',
        '-gencode=arch=compute_89,code=sm_89',
        '-gencode=arch=compute_89,code=compute_89',
        '--compiler-options', '-fPIC,-O3',
    ]
}

setup(
    name="custom_rasterizer",
    version="0.1",
    packages=find_packages(),
    ext_modules=[
        CUDAExtension(
            name="custom_rasterizer_kernel",
            sources=[
                "./lib/custom_rasterizer_kernel/rasterizer.cpp",
                "./lib/custom_rasterizer_kernel/rasterizer_gpu.cu",
                "./lib/custom_rasterizer_kernel/grid_neighbor.cpp",
            ],
            extra_compile_args=extra_compile_args,
        ),
    ],
    cmdclass={"build_ext": BuildExtension},
)
SETUP_EOF

echo ""
echo "=================================================="
echo "Building custom_rasterizer wheel..."
echo "=================================================="
echo ""

# Build the custom_rasterizer wheel
python3 -m build --wheel --no-isolation

# Copy wheel to output directory
mkdir -p /build_workspace/wheels
cp dist/*.whl /build_workspace/wheels/

echo ""
echo "✓ custom_rasterizer wheel built successfully!"
echo ""

# Now build DifferentiableRenderer (mesh_inpaint_processor)
cd /build_workspace/ComfyUI-Hunyuan3d-2-1/hy3dpaint/DifferentiableRenderer

# Backup original setup.py
cp setup.py setup.py.original 2>/dev/null || true

# Create setup.py for DifferentiableRenderer
cat > setup.py << 'SETUP_EOF'
from setuptools import setup, find_packages
from torch.utils.cpp_extension import BuildExtension, CUDAExtension
import os

# Set CUDA architecture
os.environ['TORCH_CUDA_ARCH_LIST'] = '8.9'
os.environ['TORCH_CUDA_VERSION_CHECK'] = '0'

# Simple, clean compilation flags
extra_compile_args = {
    'cxx': [
        '-std=c++17',
        '-O3',
    ],
    'nvcc': [
        '-std=c++17',
        '--expt-relaxed-constexpr',
        '--expt-extended-lambda',
        '--use_fast_math',
        '-gencode=arch=compute_89,code=sm_89',
        '-gencode=arch=compute_89,code=compute_89',
        '--compiler-options', '-fPIC,-O3',
    ]
}

setup(
    name="mesh_inpaint_processor",
    version="0.0.0",
    packages=find_packages(),
    ext_modules=[
        CUDAExtension(
            name="DifferentiableRenderer",
            sources=[
                "./lib/rasterizer.cpp",
                "./lib/rasterizer_gpu.cu",
            ],
            extra_compile_args=extra_compile_args,
        ),
    ],
    cmdclass={"build_ext": BuildExtension},
)
SETUP_EOF

echo ""
echo "=================================================="
echo "Building mesh_inpaint_processor wheel..."
echo "=================================================="
echo ""

# Build the DifferentiableRenderer wheel
python3 -m build --wheel --no-isolation

# Copy wheel to output directory
cp dist/*.whl /build_workspace/wheels/

echo ""
echo "=================================================="
echo "✓ All wheels built successfully!"
echo "=================================================="
echo ""
ls -lh /build_workspace/wheels/
echo ""
echo "Wheels built:"
ls -1 /build_workspace/wheels/
echo ""
echo "Torch version:"
python3 -m pip show torch | grep Version || true
echo ""
