#!/bin/sh
set -ue

bash /update-aliases.sh

install -d -m 0750 -o root -g postfix /var/spool/postfix/dovecot

pids=""
start_svc() {
  ( "$@" ) &
  p="$!"
  pids="$pids $p"
}

start_svc runuser -u nobody -- python3 /sender-check.py
start_svc postfix start-fg
start_svc opendkim -f -x /etc/opendkim/opendkim.conf

kill_and_exit() {
  for pid in $pids; do
    kill "$pid" 2>/dev/null || true
  done
  exit $1
}

trap 'kill_and_exit 130' INT TERM

while true; do
  for pid in $pids; do
    if ! kill -0 "$pid" 2>/dev/null; then
      wait "$pid"
      kill_and_exit $?
    fi
  done
  sleep 1
done
