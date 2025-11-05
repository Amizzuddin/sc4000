ARG REPOSITORY
ARG ROOT_DIRECTORY=/root
ARG WORKSPACE=${ROOT_DIRECTORY}/${REPOSITORY}
############################################### BASE IMAGE ###############################################
FROM nvidia/cuda:11.8.0-runtime-ubuntu22.04 AS base

ARG WORKSPACE
ARG REPOSITORY

ENV PROJECT=${REPOSITORY}
ENV PYTHONPATH=${WORKSPACE}

ENV DEBIAN_FRONTEND=noninteractive

SHELL ["/bin/bash", "-c"]

RUN echo alias ll=\'ls -alF\' >>  ~/.bashrc


# APT PACKAGES related
RUN --mount=target=/var/lib/apt/lists,type=cache,id=apt \
    --mount=target=/var/cache/apt,type=cache,id=apt \
    apt-get update && apt-get install -y --no-install-recommends \
    wget \
    python3-pip \
    python3-dev \
    python-is-python3 \
    build-essential

COPY requirements.txt ./
RUN --mount=type=cache,id=pip,target=/root/.cache \
    python3 -m pip install --upgrade -r requirements.txt

############################################### PRODUCTION IMAGE ###############################################
FROM base AS prod
ARG REPOSITORY
ARG ROOT_DIRECTORY
ARG WORKSPACE

# Add the build and remove source files

############################################### DEVELOPMENT IMAGE ###############################################
FROM base AS dev

ARG WORKSPACE

# additional thing needed but should not be in production

RUN --mount=target=/var/lib/apt/lists,type=cache,id=apt \
    --mount=target=/var/cache/apt,type=cache,id=apt \
    apt-get install -y --no-install-recommends \
    ssh \
    git

# Install development python packages
COPY .devcontainer/requirements.txt .
RUN --mount=type=cache,id=pip,target=/root/.cache \
    python3 -m pip install --upgrade -r requirements.txt

# Add Git autocompletion
RUN echo "source /usr/share/bash-completion/completions/git" >> ~/.bashrc

# Ensure a stable /usr/local/bin/python symlink so tools that look for
# /usr/local/bin/python (some VS Code components) find the container python.
RUN ln -sf /usr/bin/python3 /usr/local/bin/python

# Register an ipykernel for the image so Jupyter/VS Code can discover it
# during container startup. Use --sys-prefix so the kernel is installed
# into the image Python environment (works well for container images).
# If ipykernel is not installed this will be a no-op due to the trailing || true.
RUN python3 -m ipykernel install --sys-prefix --name devcontainer --display-name "Python (devcontainer)" || true

# Set this for podman devcontainer mounting source code folder from host
# otherwise there is warning dubious ownership
RUN git config --global --add safe.directory "*"

WORKDIR ${WORKSPACE}
