FROM ghcr.io/astral-sh/uv:0.13.13@sha256:985fdfe77044010e96d447babc59c74fe28481e753d83300cd834a0737aec522 AS uv
FROM ubuntu:24.04@sha256:0441d7a15b4d567b3e581c598cea45bd2f38cb2834c3b706550c8bebf075064f

LABEL org.opencontainers.image.title="HAOS AI Automation Desktop" \
      org.opencontainers.image.source="https://github.com/oirehT/haos-ai-docker-automation-image"

# Refresh base packages, then install the desktop and vendor application dependencies.
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get upgrade -y --with-new-pkgs --no-install-recommends \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bubblewrap ca-certificates curl dbus dbus-x11 fonts-dejavu-core fonts-liberation \
        git gnome-keyring libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 \
        libatspi2.0-0t64 libcairo2 libcups2t64 libcurl4t64 libgbm1 libgdk-pixbuf-2.0-0 \
        libgl1 libglib2.0-0t64 libglib2.0-bin libgtk-3-0t64 libnotify4 libnspr4 libnss3 \
        libpango-1.0-0 libpulse0 libsecret-1-0 libsecret-tools libsqlite3-0 libssl3t64 libstdc++6 libtss2-esys-3.0.2-0t64 \
        libtss2-mu-4.0.1-0t64 libtss2-tcti-device0t64 libudev1 libusb-1.0-0 libvulkan1 \
        libx11-xcb1 libxcb-dri3-0 libxcomposite1 libxdamage1 libxfixes3 libxkbcommon0 \
        libxrandr2 libxss1 libxtst6 mesa-vulkan-drivers nginx novnc openssh-client openssl \
        supervisor systemd thunar tini trash-cli util-linux websockify wget \
        x11-utils x11vnc xauth xdg-utils xfce4-panel xfce4-session xfce4-settings \
        xfce4-terminal xfdesktop4 xfwm4 xz-utils xvfb \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 1100 desktop \
    && useradd --uid 1100 --gid desktop --home-dir /data/home --no-create-home --shell /bin/bash desktop

WORKDIR /data
COPY --from=uv /uv /uvx /usr/local/bin/
COPY --chmod=0755 runtime/entrypoint runtime/desktop-process runtime/install-apps runtime/retain-installers /usr/local/lib/haos-desktop/
COPY runtime/packages.env runtime/supervisord.conf runtime/nginx.conf runtime/tmpfiles.conf runtime/installers-0.1.3.sha256 /etc/haos-desktop/
COPY runtime/mimeapps.list /etc/xdg/mimeapps.list
COPY runtime/obsidian.desktop /usr/share/applications/obsidian.desktop
COPY web/ /usr/share/novnc/

EXPOSE 8099
ENTRYPOINT ["/usr/bin/tini", "-g", "--", "/usr/local/lib/haos-desktop/entrypoint"]
