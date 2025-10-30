FROM yanwk/comfyui-boot:cu128-megapak

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
#ENV CUDA_HOME=/usr/local/cuda-13.0
#ENV CUDA_HOME=/usr/local/lib/python3.12/site-packages/nvidia/cu128
ENV PATH=${CUDA_HOME}/bin:${PATH}
ENV LD_LIBRARY_PATH=${CUDA_HOME}/lib64:${LD_LIBRARY_PATH}

# Remove Qt libraries that might cause conflicts
RUN zypper remove -y --clean-deps libQt5Core5 libQt5Gui5 libQt5Widgets5 libQt5Network5 || true

# Install build tools needed for CUDA extension compilation
RUN zypper install -y --no-confirm gcc gcc-c++ make ninja

# Install Python dependencies
RUN pip install nvidia-ml-py nvidia-cuda-nvcc nvidia-cuda-nvrtc \
    qwen_vl_utils PyWavelets modelscope pymeshlab pytorch-lightning \
    meshlib natsort xatlas \
    --break-system-packages --root-user-action=ignore

# Configure nvidia library path
#RUN echo '/usr/local/lib/python3.13/site-packages/nvidia/cu13/lib' > /etc/ld.so.conf.d/nvidia-cu13.conf && \
#    ldconfig

# Copy setup scripts
#COPY install-cuda-toolkit.sh /tmp/install-cuda-toolkit.sh
#COPY fix-hunyuan-compilation.sh /tmp/fix-hunyuan-compilation.sh

# Install CUDA Toolkit 13.0
#RUN chmod +x /tmp/install-cuda-toolkit.sh && \
#    /tmp/install-cuda-toolkit.sh && \
#    rm /tmp/install-cuda-toolkit.sh

# Set working directory
WORKDIR /root

# Run ComfyUI installation and setup
RUN chmod +x /root/ComfyUI/install-requirements.sh && \
    /root/ComfyUI/install-requirements.sh || true

# Expose ComfyUI port
EXPOSE 8188

# Default command
CMD ["/bin/bash", "/runner-scripts/entrypoint.sh"]