#!/bin/bash
set -euo pipefail
CLOUD_INIT_TIMEOUT=${CLOUD_INIT_TIMEOUT:-300}

wait_for_cloud_init() {
    local instance=$1
    echo -n "Waiting for cloud-init to finish"
    if ! lxc exec "$instance" -- timeout "$CLOUD_INIT_TIMEOUT" cloud-init status --wait; then
        echo "cloud-init did not finish within ${CLOUD_INIT_TIMEOUT}s for $instance; continuing" >&2
        lxc exec "$instance" -- cloud-init status --long || true
    fi
}
name=${1-backend-server-test}

BACKEND_SERVER_PATH=$(dirname "${BASH_SOURCE[0]}")/../

lxc_env() {
    lxc exec "$name" --env DEBIAN_FRONTEND=noninteractive --env NEEDRESTART_MODE=a -- "$@"
}

echo -n "Removing any previous images..."
lxc image delete "$name" 2>/dev/null || true
lxc delete -f "$name" 2>/dev/null || true
echo "done."
echo -n "Creating lxc vm..."
lxc launch ubuntu:22.04 "$name" --quiet \
    -c security.nesting=true \
    -c security.privileged=true \
    -c raw.lxc="lxc.apparmor.profile=unconfined"
echo "done."
wait_for_cloud_init "$name"

# install stuff
sed 's/^#.*//' "$BACKEND_SERVER_PATH"/purge-packages.txt \
    | lxc_env xargs apt-get purge -y
lxc_env apt-get autoremove --yes
lxc_env apt-get update
lxc_env apt-get upgrade --yes

# We explicitly ignore the `cosign` package here because that requires special apt
# configuration to install. This step is just pre-installing packages for faster local
# test iteration, so it's not a disaster that we don't install it here. When we upgrade
# to Resolute 26.04 from Jammy 22.04 we can remove this filter.
sed 's/^#.*//' "$BACKEND_SERVER_PATH"/core-packages.txt \
    | grep -v --fixed-strings cosign \
    | lxc_env xargs apt-get install --no-install-recommends -y

sed 's/^#.*//' "$BACKEND_SERVER_PATH"/packages.txt \
    | lxc_env xargs apt-get install --no-install-recommends -y

lxc_env bash -c "cat <<'EOF' >/etc/sysctl.d/99-unprivileged-ports.conf
net.ipv4.ip_unprivileged_port_start = 0
EOF
sysctl -w net.ipv4.ip_unprivileged_port_start=0 >/dev/null"

# LXD publishes this VM by archiving its filesystem, then CI unpacks that
# archive to create each test container. Docker can put a special device file
# in /var/lib/docker while it runs; the nested CI environment cannot recreate
# that file during unpacking. Docker's data directory is only runtime state, so
# stop Docker and remove it before publishing. Docker creates a fresh directory
# when a test container starts.
lxc_env systemctl stop docker.service docker.socket || true
lxc_env rm -rf /var/lib/docker

# preload ehrql:v1
#lxc exec "$name" -- docker pull ghcr.io/opensafely-core/ehrql:v1

lxc stop "$name"
time lxc publish --quiet "$name" --alias "$name"
# GHA version of lxd doesn't have this, so don't error
lxc image set-property "$name" description "Test image for backend-server project" || true
lxc delete "$name"
