FROM pytorch/pytorch:2.5.0-cuda12.4-cudnn9-devel

# System packages
RUN apt-get update && apt-get install -y \
    git curl wget htop tmux vim \
    libgl1-mesa-glx libglib2.0-0 \
    openssh-server build-essential \
    && rm -rf /var/lib/apt/lists/*

# Rust (pre-built so packages like rustbpe compile without per-project Rust install)
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
ENV PATH="/root/.cargo/bin:$PATH"

# uv
COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv

# Fixed venv path — uv run works from /working at runtime
ENV UV_PROJECT_ENVIRONMENT=/opt/venv
# Default cache dir — overridden to /working/.uv-cache at runtime for persistence
ENV UV_CACHE_DIR=/tmp/uv-cache

# Initialize venv and install tier packages
# torch is already provided by the pytorch base image — do not reinstall
RUN uv venv /opt/venv --python 3.11
RUN uv pip install --python /opt/venv \
    numpy scipy pandas pyarrow \
    transformers tokenizers datasets huggingface_hub \
    tiktoken sentencepiece \
    rustbpe \
    wandb \
    tqdm requests pyyaml einops \
    matplotlib

# Entrypoint bootstrap (generic — works for any project via REPO_NAME/GITHUB_REPO env vars)
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8888 8000 22

CMD ["/entrypoint.sh"]
