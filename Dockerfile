FROM archlinux:latest

# 1. Cập nhật hệ thống và cài các gói có sẵn
RUN pacman -Syu --noconfirm && \
    pacman -S --noconfirm --needed \
        base-devel \
        xfce4 \
        xfce4-goodies \
        xorg-server \
        xorg-xinit \
        xorg-xwayland \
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
        autoconf \
        automake \
        libtool \
        pkgconf \
        nasm \
        libx11 \
        libxfixes \
        libxrandr \
        libxdamage \
        libxext \
        libxrender \
        openssl \
        pam \
        libjpeg-turbo \
        libepoxy \
        libxml2 \
        fuse2 \
        libcap \
        systemd-libs && \
    pacman -Scc --noconfirm

# 2. Tải và cài xrdp + xorgxrdp từ mã nguồn
RUN git clone https://github.com/neutrinolabs/xrdp.git /tmp/xrdp && \
    cd /tmp/xrdp && \
    ./bootstrap && \
    ./configure --enable-vsock --enable-fuse --enable-jpeg --enable-mp3lame=no --enable-opus=no --enable-fdkaac=no --enable-rdpdr=yes --enable-freerdp=no --enable-painter=yes --enable-tests=no --enable-xrdpdebug=no --enable-ipv6=yes && \
    make -j$(nproc) && \
    make install && \
    git clone https://github.com/neutrinolabs/xorgxrdp.git /tmp/xorgxrdp && \
    cd /tmp/xorgxrdp && \
    ./bootstrap && \
    ./configure && \
    make -j$(nproc) && \
    make install && \
    rm -rf /tmp/xrdp /tmp/xorgxrdp

# 3. Cài bore từ binary
RUN curl -sSL https://github.com/ekzhang/bore/releases/latest/download/bore-v0.6.0-x86_64-unknown-linux-musl.tar.gz \
    | tar xz -C /usr/local/bin && \
    chmod +x /usr/local/bin/bore

# 4. Tạo user và cấu hình
ARG USERNAME=arch
ARG USERPASS=arch
RUN useradd -m -G wheel -s /bin/bash ${USERNAME} && \
    echo "${USERNAME}:${USERPASS}" | chpasswd && \
    echo "%wheel ALL=(ALL) ALL" >> /etc/sudoers && \
    echo "exec startxfce4" > /home/${USERNAME}/.xinitrc && \
    chown ${USERNAME}:${USERNAME} /home/${USERNAME}/.xinitrc

# 5. Cấu hình xrdp
RUN sed -i 's/^#runtime_user=xrdp/runtime_user=xrdp/' /etc/xrdp/xrdp.ini && \
    sed -i 's/^#runtime_group=xrdp/runtime_group=xrdp/' /etc/xrdp/xrdp.ini

# 6. Cấu hình SSH
RUN ssh-keygen -A && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config

# 7. Copy các file của bạn
COPY proxy.py /proxy.py
COPY index.html /var/www/index.html
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 3389 22 8080

ENTRYPOINT ["/entrypoint.sh"]
