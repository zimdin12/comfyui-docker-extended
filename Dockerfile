FROM yanwk/comfyui-boot:cu128-megapak

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive

# Remove Qt libraries that might cause conflicts
RUN zypper remove -y --clean-deps libQt5Core5 libQt5Gui5 libQt5Widgets5 libQt5Network5 || true

# Install build tools needed for CUDA extension compilation
RUN zypper install -y --no-confirm gcc gcc-c++ make ninja

# Install Python dependencies
RUN pip install nvidia-ml-py nvidia-cuda-nvcc nvidia-cuda-nvrtc \
    qwen_vl_utils PyWavelets modelscope pymeshlab pytorch-lightning \
    meshlib natsort xatlas \
    --break-system-packages --root-user-action=ignore

# Set working directory
WORKDIR /root

# Run ComfyUI installation and setup
RUN chmod +x /root/ComfyUI/install-requirements.sh && \
    /root/ComfyUI/install-requirements.sh || true

# Expose ComfyUI port
EXPOSE 8188

# Default command
CMD ["/bin/bash", "/runner-scripts/entrypoint.sh"]