# ComfyUI with Hunyuan3D 2.1 - Docker Setup

Clean Docker setup for running ComfyUI with Hunyuan3D 2.1 support on Windows with Docker Desktop + WSL2.

## Prerequisites

- Windows 10/11 with WSL2 enabled
- Docker Desktop for Windows with WSL2 backend
- NVIDIA GPU (RTX 4090 recommended) with drivers installed
- NVIDIA Container Toolkit configured in Docker Desktop

## Quick Start

### 1. Build the wheel-builder container

```bash
docker compose build wheel-builder
```

### 2. Build the wheels

This will build both `custom_rasterizer` and `mesh_inpaint_processor` (DifferentiableRenderer) wheels compatible with Python 3.12:

```bash
docker compose --profile build run --rm wheel-builder
```

The wheels will be saved to a Docker volume named `builder-cache` at `/build_workspace/wheels` and will have the `cp312` tag for Python 3.12 compatibility.

### 3. Build and start ComfyUI

```bash
docker compose up -d --build
```

### 4. Install the wheels in ComfyUI

```bash
./build-and-install-wheels.sh
```

Or install them manually:

```bash
docker compose exec comfyui pip install /build_workspace/wheels/custom_rasterizer-*.whl --break-system-packages
docker compose exec comfyui pip install /build_workspace/wheels/mesh_inpaint_processor-*.whl --break-system-packages
```

### 5. Access ComfyUI

Open your browser to: http://localhost:8188

## Project Structure

```
.
├── Dockerfile                    # Main ComfyUI container (Python 3.12)
├── Dockerfile.wheel-builder      # Wheel building container (Python 3.12 + CUDA 12.8)
├── docker-compose.yml            # Service orchestration
├── build_wheels.sh               # Wheel build script (runs in builder container)
├── build-and-install-wheels.sh   # Helper script for building and installing wheels
├── .dockerignore                 # Docker build exclusions
├── .gitignore                    # Git exclusions
├── .env.example                  # Example environment configuration
└── README.md                     # This file
```

## How It Works

### The Problem

Hunyuan3D requires compiling CUDA extensions (`custom_rasterizer` and `mesh_inpaint_processor`). The main ComfyUI container uses:
- **OpenSUSE Leap** with modern glibc (2.38+) and GCC 14.3.0
- **Python 3.12**

This modern toolchain causes compilation failures. The solution is to build wheels in a compatible environment.

### The Solution

1. **wheel-builder container**: Ubuntu 24.04 + Python 3.12 + CUDA 12.8
   - Matches the Python version of the main container (3.12)
   - Uses compatible toolchain (glibc 2.39, GCC 13.2)
   - Builds binary wheels that work in the main container

2. **Main container**: Uses pre-built wheels
   - No compilation needed
   - Just install the wheels and run

## Container Management

### Start ComfyUI
```bash
docker compose up -d
```

### Stop ComfyUI
```bash
docker compose down
```

### View logs
```bash
docker compose logs -f comfyui
```

### Access container shell
```bash
docker compose exec comfyui bash
```

### Rebuild after changes
```bash
docker compose down
docker compose build
docker compose up -d
```

### Rebuild wheels (if needed)
```bash
# Rebuild the wheel-builder container
docker compose build wheel-builder

# Build new wheels
docker compose --profile build run --rm wheel-builder

# Reinstall in ComfyUI
docker compose exec comfyui pip install --force-reinstall /build_workspace/wheels/*.whl --break-system-packages
```

## Troubleshooting

### "ERROR: not a supported wheel on this platform"

This means the Python versions don't match. Check:

```bash
# In wheel-builder (should be Python 3.12.x)
docker compose run --rm wheel-builder python3.12 --version

# In ComfyUI (should be Python 3.12.x)
docker compose exec comfyui python3 --version
```

If they don't match, rebuild the wheel-builder container.

### CUDA out of memory

Your GPU doesn't have enough VRAM. Try:
- Using smaller models
- Reducing batch size
- Closing other GPU applications

### Wheels fail to build

Check the build output for errors:
```bash
docker compose --profile build run --rm wheel-builder
```

Common issues:
- Missing CUDA toolkit (check `nvcc --version` in wheel-builder)
- Wrong CUDA architecture (currently set to 8.9 for RTX 4090)
- Source files not found (check repository cloning)

## Configuration

### Environment Variables

You can customize the setup by creating a `.env` file in the project root. See `.env.example` for available options:

- `CONTAINER_NAME` - Name for the ComfyUI container (default: comfyui)
- `COMFYUI_PORT` - Port to expose ComfyUI on (default: 8188)
- `VOLUME_NAME` - Docker volume name for ComfyUI data (default: comfyui)
- `CLI_ARGS` - Additional CLI arguments for ComfyUI (optional)

### GPU Architecture

The containers are configured for **RTX 4090** (compute capability 8.9). If you have a different GPU, update these locations:

**Dockerfile.wheel-builder:36**
```dockerfile
ENV TORCH_CUDA_ARCH_LIST=8.9
```

**build_wheels.sh:36 and 105** (for both wheels)
```bash
os.environ['TORCH_CUDA_ARCH_LIST'] = '8.9'
```

**build_wheels.sh:50-51 and 119-120** (NVCC flags)
```bash
'-gencode=arch=compute_89,code=sm_89',
'-gencode=arch=compute_89,code=compute_89',
```

Replace `8.9` and `89` with your GPU's compute capability:
- **RTX 3090**: 8.6 → `TORCH_CUDA_ARCH_LIST=8.6` and `arch=compute_86,code=sm_86`
- **RTX 4080**: 8.9 (same as 4090)
- **RTX 3080**: 8.6 (same as 3090)
- **Other GPUs**: Check [NVIDIA's CUDA GPU list](https://developer.nvidia.com/cuda-gpus)

## Technical Details

- **Base image (ComfyUI)**: `yanwk/comfyui-boot:cu128-megapak`
- **Base image (wheel-builder)**: `ubuntu:24.04`
- **Python version**: 3.12.x (both containers)
- **CUDA version**: 12.8
- **Wheel tags**: `cp312-cp312-linux_x86_64`

## Data Persistence

ComfyUI data is stored in a Docker volume named `comfyui`. This includes:
- Custom nodes
- Models
- Generated images
- Configuration files

Build cache and wheels are stored in a Docker volume named `builder-cache` at `/build_workspace`.

## Support

For issues related to:
- **ComfyUI**: https://github.com/comfyanonymous/ComfyUI/issues
- **Hunyuan3D**: https://github.com/visualbruno/ComfyUI-Hunyuan3d-2-1/issues
- **This setup**: Check the troubleshooting section above

## License

This Docker setup is provided as-is for use with ComfyUI and Hunyuan3D. Please refer to the respective project licenses.
