#!/bin/bash
set -euo pipefail

user=$1
backend=$2
TEST=${TEST:-}

# generate clean authorized_keys file from current sources list. This
# will drop keys that have been removed from this repo
tmp=$(mktemp)

# start with explicit keys from this repo
if test -f "keys/$backend/$user"; then
    cat "keys/$backend/$user" > "$tmp"
fi

# ensure .ssh directory exists
ssh_directory="/home/$user/.ssh"
mkdir -p "$ssh_directory"
chown -R "$user:$user" "$ssh_directory"
chmod -R 0700 "$ssh_directory"

# replace authorized_keys file
authorized_keys_file="$ssh_directory/authorized_keys"
mv "$tmp" "$authorized_keys_file"
chown "$user:$user" "$authorized_keys_file"
chmod 0600 "$authorized_keys_file"
