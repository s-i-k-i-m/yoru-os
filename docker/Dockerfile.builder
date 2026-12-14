FROM archlinux:latest

RUN pacman-key --init && \
    pacman -Syu --noconfirm && \
    pacman -S --noconfirm --needed \
      archiso \
      dos2unix \
      findutils \
      coreutils \
      grep \
      sed && \
    pacman -Scc --noconfirm

WORKDIR /workspace
ENTRYPOINT ["/usr/bin/bash", "/workspace/scripts/build-iso.sh"]
