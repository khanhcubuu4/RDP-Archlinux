FROM archlinux:latest

# 1. Cài base + XFCE + công cụ cần thiết
RUN pacman -Syu --noconfirm && \
    pacman -S --noconfirm --needed \
        base-devel \
        xfce4 \
        xfce4-goodies \
        xorg-server \
        xorg-xinit \
        openssh \
        python \
        sudo \
        curl \
        ttf-dejavu \
        git \
        nano \
        unzip \
        zip \
        wget \
        fuse2 \
        go && \
    pacman -Scc --noconfirm

# 2. Tạo user builder để chạy makepkg (makepkg không cho chạy bằng root)
RUN useradd -m builder && \
    echo "builder ALL=(ALL) NOPASSWD: ALL" >> /etc/sudoers

# 3. Build và cài yay dưới quyền builder
USER builder
WORKDIR /home/builder

RUN git clone https://aur.archlinux.org/yay.git /tmp/yay && \
    cd /tmp/yay && \
    makepkg -si --noconfirm && \
    cd /home/builder && rm -rf /tmp/yay

# 4. Cài xrdp + xorgxrdp từ AUR
RUN yay -S --noconfirm xrdp xorgxrdp

# 5. Quay lại root
USER root
WORKDIR /

# 6. Tải cloudflared
RUN curl -sSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 \
        -o /usr/local/bin/cloudflared && \
    chmod +x /usr/local/bin/cloudflared

# 7. Tạo user arch
ARG USERNAME=arch
ARG USERPASS=arch
RUN useradd -m -G wheel -s /bin/bash ${USERNAME} && \
    echo "${USERNAME}:${USERPASS}" | chpasswd && \
    echo "%wheel ALL=(ALL) ALL" >> /etc/sudoers && \
    echo "exec startxfce4" > /home/${USERNAME}/.xinitrc && \
    chown ${USERNAME}:${USERNAME} /home/${USERNAME}/.xinitrc

# 8. Cấu hình SSH
RUN ssh-keygen -A && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config

# 9. Copy các file
COPY proxy.py /proxy.py
COPY index.html /var/www/index.html
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3389 22 8080

ENTRYPOINT ["/entrypoint.sh"]
