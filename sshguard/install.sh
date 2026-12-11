#!/bin/sh
set -eu

cd "$(dirname "$0")"
sh -n sshguard.conf
install -m 644 sshguard.conf /etc/sshguard/sshguard.conf
install -m 644 whitelist /etc/sshguard/whitelist
systemctl enable sshguard
systemctl restart sshguard
