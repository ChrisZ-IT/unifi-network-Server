FROM debian:stable-slim

ARG UNIFI_VER="10.6.109"
ARG MONGODB_VER="8.0"

RUN useradd --no-log-init -u 1026 -g 100 -m -s /usr/sbin/nologin unifi

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    gnupg \
    ca-certificates \
    && curl -fsSL https://pgp.mongodb.com/server-${MONGODB_VER}.asc | \
    gpg -o /usr/share/keyrings/mongodb-server-${MONGODB_VER}.gpg --dearmor \
    && echo "deb [ signed-by=/usr/share/keyrings/mongodb-server-${MONGODB_VER}.gpg ] https://repo.mongodb.org/apt/debian bookworm/mongodb-org/${MONGODB_VER} main" | \
    tee /etc/apt/sources.list.d/mongodb-org-${MONGODB_VER}.list \
    && rm -rf /var/lib/apt/lists/*

RUN apt-get update \
    && curl -fSL "https://dl.ui.com/unifi/${UNIFI_VER}/unifi_sysvinit_all.deb" -o /tmp/unifi.deb \
    && apt-get install -y --no-install-recommends /tmp/unifi.deb \
    && rm /tmp/unifi.deb \
    && rm -rf /var/lib/apt/lists/* \
    && chown -R 1026:100 /usr/lib/unifi /var/log/unifi /var/lib/unifi /var/run/unifi

# Device & Network Discovery
# 1900/udp - UPnP / L2 device discovery (Make controller discoverable on L2)
# 10001/udp - UniFi AP / device discovery
# 10101/udp - UniFi device discovery / adoption broadcast

# Core Management & Device Communication
# 3478/udp  - STUN (NAT traversal & real-time device status)
# 5514/udp  - Remote syslog capture from UniFi devices
# 5671/tcp  - AMQPS (RabbitMQ / encrypted message broker)
# 8080/tcp  - Device inform & firmware upgrade HTTP traffic
# 8443/tcp  - Web UI & API (HTTPS)
# 8444/tcp  - Secondary internal HTTPS / management portal

# Guest Portal & Hotspot Redirection
# 8843/tcp  - HTTPS guest portal redirection
# 8880/tcp  - HTTP guest portal redirection
# 8881/tcp  - Guest portal redirector (HTTP)
# 8882/tcp  - Guest portal redirector (HTTPS)

# Throughput Testing & Database
# 6789/tcp  - UniFi mobile app speed test
# 27117/tcp - Local MongoDB database (not exposed. internal only)
EXPOSE 1900/udp \
       10001/udp \
       10101/udp \
       3478/udp \
       5514/udp \
       5671/tcp \
       8080/tcp \
       8443/tcp \
       8444/tcp \
       8843/tcp \
       8880/tcp \
       8881/tcp \
       8882/tcp \
       6789/tcp

USER 1026:100
WORKDIR /usr/lib/unifi
ENTRYPOINT ["/usr/bin/java", \
  "-Djava.awt.headless=true", \
  "-Dfile.encoding=UTF-8", \
  "--add-opens", "java.base/java.lang=ALL-UNNAMED", \
  "--add-opens", "java.base/java.time=ALL-UNNAMED", \
  "--add-opens", "java.base/sun.security.util=ALL-UNNAMED", \
  "--add-opens", "java.base/java.io=ALL-UNNAMED", \
  "--add-opens", "java.rmi/sun.rmi.transport=ALL-UNNAMED"]

CMD ["-Xmx1024M", "-jar", "/usr/lib/unifi/lib/ace.jar", "start"]
