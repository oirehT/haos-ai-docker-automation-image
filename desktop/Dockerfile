FROM ubuntu:24.04

LABEL org.opencontainers.image.title="HAOS AI Automation Desktop" \
      org.opencontainers.image.source="https://github.com/oirehT/haos-ai-docker-automation-image"

# Install the desktop and vendor application dependencies from Ubuntu.
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bubblewrap ca-certificates curl dbus dbus-x11 fonts-dejavu-core fonts-liberation \
        git gnome-keyring libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 \
        libatspi2.0-0t64 libcairo2 libcups2t64 libcurl4t64 libgbm1 libgdk-pixbuf-2.0-0 \
        libgl1 libglib2.0-0t64 libglib2.0-bin libgtk-3-0t64 libnotify4 libnspr4 libnss3 \
        libpango-1.0-0 libpulse0 libsecret-1-0 libsecret-tools libssl3t64 libtss2-esys-3.0.2-0t64 \
        libtss2-mu-4.0.1-0t64 libtss2-tcti-device0t64 libudev1 libusb-1.0-0 libvulkan1 \
        libx11-xcb1 libxcb-dri3-0 libxcomposite1 libxdamage1 libxfixes3 libxkbcommon0 \
        libxrandr2 libxss1 libxtst6 mesa-vulkan-drivers nginx novnc openssh-client openssl \
        supervisor thunar tini websockify wget \
        x11-utils x11vnc xauth xdg-utils xfce4-panel xfce4-session xfce4-settings \
        xfce4-terminal xfdesktop4 xfwm4 xz-utils xvfb \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 1100 desktop \
    && useradd --uid 1100 --gid desktop --home-dir /data/home --no-create-home --shell /bin/bash desktop

WORKDIR /data
COPY --chmod=0755 runtime/entrypoint runtime/desktop-process runtime/install-apps /usr/local/lib/haos-desktop/
COPY runtime/packages.env runtime/supervisord.conf runtime/nginx.conf /etc/haos-desktop/
COPY runtime/mimeapps.list /etc/xdg/mimeapps.list
COPY runtime/obsidian.desktop /usr/share/applications/obsidian.desktop
COPY web/ /usr/share/novnc/

EXPOSE 8099
ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/usr/local/lib/haos-desktop/entrypoint"]
