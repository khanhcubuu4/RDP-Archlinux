FROM archlinux:latest

# Cài base + XFCE + xrdp + openssh + python + bore
RUN pacman -Syu --noconfirm && \
    pacman -S --noconfirm --needed \
        base-devel \
        xfce4 \
        xfce4-goodies \
        xorg-server \
        xorg-xinit \
        xorgxrdp \
        xrdp \
        openssh \
        python \
        python-pip \
        sudo \
        curl \
        ttf-dejavu \
        firefox \
        git \
        nano \
        unzip \
        zip && \
    pacman -Scc --noconfirm

# bore không có trong repo chính thức — tải binary
RUN curl -sSL https://github.com/ekzhang/bore/releases/latest/download/bore-v0.6.0-x86_64-unknown-linux-musl.tar.gz \
    | tar xz -C /usr/local/bin

# Tạo user
ARG USERNAME=arch
ARG USERPASS=arch
RUN useradd -m -G wheel -s /bin/bash ${USERNAME} && \
    echo "${USERNAME}:${USERPASS}" | chpasswd && \
    echo "%wheel ALL=(ALL) ALL" >> /etc/sudoers

# Cấu hình xrdp
RUN echo "exec startxfce4" > /home/${USERNAME}/.xinitrc && \
    chown ${USERNAME}:${USERNAME} /home/${USERNAME}/.xinitrc && \
    sed -i 's/^#runtime_user=xrdp/runtime_user=xrdp/' /etc/xrdp/xrdp.ini && \
    sed -i 's/^#runtime_group=xrdp/runtime_group=xrdp/' /etc/xrdp/xrdp.ini

# Cấu hình SSH
RUN ssh-keygen -A && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config

COPY proxy.py /proxy.py
COPY index.html /var/www/index.html
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3389 22 8080

ENTRYPOINT ["/entrypoint.sh"]
