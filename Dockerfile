FROM ubuntu:24.04

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && install -d -m 0755 /etc/apt/keyrings \
    && curl -fsSL https://dl.winehq.org/wine-builds/winehq.key \
        -o /etc/apt/keyrings/winehq-archive.key \
    && curl -fsSL https://dl.winehq.org/wine-builds/ubuntu/dists/noble/winehq-noble.sources \
        -o /etc/apt/sources.list.d/winehq-noble.sources \
    && dpkg --add-architecture i386 \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        fonts-liberation winehq-stable=11.0.0.0~noble-1 xauth xvfb \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home mt5 \
    && install -d -o mt5 -g mt5 /opt/mt5 \
    && install -d -m 1777 /tmp/.X11-unix

ENV HOME=/home/mt5
ENV LANG=C.UTF-8
ENV WINEARCH=wow64
ENV WINEDEBUG=-all,err+all
ENV WINEDLLOVERRIDES=mscoree,mshtml=

COPY scripts/install-mt5.sh /usr/local/bin/
USER mt5
RUN /usr/local/bin/install-mt5.sh /opt/mt5

COPY scripts/compile.sh /usr/local/bin/
ENTRYPOINT ["/usr/local/bin/compile.sh"]
