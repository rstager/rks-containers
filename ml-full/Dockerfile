FROM ghcr.io/rstager/ml-torch:latest

RUN uv pip install --python /opt/venv \
    flash-attn \
    deepspeed accelerate \
    peft bitsandbytes \
    xformers \
    opencv-python-headless \
    scikit-learn scikit-image \
    jupyterlab ipywidgets
