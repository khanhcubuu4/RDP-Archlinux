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
        python-pip \
        sudo \
        curl \
        ttf-dejavu \
        git \
        nano \
        unzip \
        zip \
        wget \
        fuse2 \
        nasm && \
    pacman -Scc --noconfirm

# 2. Cài yay (AUR helper)
RUN git clone https://aur.archlinux.org/yay.git /tmp/yay && \
    cd /tmp/yay && \
    makepkg -si --noconfirm && \
    cd / && rm -rf /tmp/yay

# 3. Cài xrdp và xorgxrdp từ AUR
RUN yay -S --noconfirm xrdp xorgxrdp

# 4. Cài bore
RUN curl -sSL https://github.com/ekzhang/bore/releases/latest/download/bore-v0.6.0-x86_64-unknown-linux-musl.tar.gz \
    | tar xz -C /usr/local/bin && \
    chmod +x /usr/local/bin/bore

# 5. Tạo user và cấu hình
ARG USERNAME=arch
ARG USERPASS=arch
RUN useradd -m -G wheel -s /bin/bash ${USERNAME} && \
    echo "${USERNAME}:${USERPASS}" | chpasswd && \
    echo "%wheel ALL=(ALL) ALL" >> /etc/sudoers && \
    echo "exec startxfce4" > /home/${USERNAME}/.xinitrc && \
    chown ${USERNAME}:${USERNAME} /home/${USERNAME}/.xinitrc

# 6. Cấu hình SSH
RUN ssh-keygen -A && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config

COPY proxy.py /proxy.py
COPY index.html /var/www/index.html
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3389 22 8080

ENTRYPOINT ["/entrypoint.sh"]
