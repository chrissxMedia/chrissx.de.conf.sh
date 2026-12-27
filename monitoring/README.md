# Monitoring

Uptime Kuma 2 and AutoKuma 2 run on ruby and tobias from this directory.
Each host keeps its own database and sends its own alerts.

## Setup

On each host, in this directory:

1. Copy `.env.example` to `.env` (`chmod 600`), fill in Kuma, Discord, SMTP
   and Pushover credentials. Quote values containing `$`.
2. Set `SITE` to `ruby` or `tobias`. It selects that host's internal monitors.
3. `docker compose up -d kuma`, then create the admin account from `.env`.
4. `docker compose up -d autokuma`, then check its logs and the dashboard.
   Notifications, groups and their child checks may need several sync cycles.

Secrets stay out of Git, but Kuma stores credentials in its database, so back
up both named volumes.
Email uses `SMTP_USERNAME` as the sender address and `mail.chrissx.de` as the
default SMTP host.

## Peer monitoring

To enable peer monitoring, generate two push tokens (`openssl rand -hex 16`).
Set `OWN_PUSH_TOKEN`, `PEER_PUSH_TOKEN`, and `PEER_URL` in `.env` on both hosts.
Each host's `OWN_PUSH_TOKEN` is the other's `PEER_PUSH_TOKEN`; `PEER_URL` is
the other host's dedicated HTTPS name. Then run:

```sh
docker compose -f docker-compose.yaml -f docker-compose.peer.yaml up -d autokuma
```

Use both Compose files for later commands while peer monitoring is enabled.
To disable it, run `docker compose up -d autokuma`. AutoKuma deletes the peer
monitors when they disappear from its configuration.

## Proxy

Each host serves its dedicated `status-ruby` or `status-tobias` name. Ruby also
serves `status.chrissx.de`. Port 3001 is published on all host IPv4 interfaces.
Both Caddy containers join `monitoring_default`. The shared `proxy` snippet in
[common.caddy](../caddy/common.caddy) forwards WebSockets to `kuma:3001`.

With peer monitoring enabled, each peer must reach `/api/push/` without extra
login. Treat push URLs as secrets.

## Alerts

Public checks run every 80s (60s under the nested `Email` subgroup) and retry
twice at 20s before marking down; the Public group polls every 20s with no
extra retries, keeping worst-case HTTP/keyword outage-to-alert latency at 150s
including the 10s probe timeout (SMTP/TCP timeouts depend on Kuma's client
defaults). Tobias's internal checks run every 180s and retry 8 times at 60s
(8min after the first failed probe; ~8–11.5min from outage to alert via the
Internal group). Only the Public and Internal groups send alerts. Each site's
Public group contains its public checks and, when enabled, both peer checks;
only tobias has an internal group. A group alerts as soon as any child is down
after its retries and reports the failing checks. Any other checks already down
at alert time join the same alert.
Failures after a group goes down appear in the hourly reminder rather than
generating another immediate alert. With both sites running, a broad outage
can trigger up to three group alerts per notification channel, plus recoveries
and reminders.

Public Pushover notifications, including recoveries, use emergency priority 2
(repeat 30s, expire after 1h); internal stays at priority -1. Discord
suppresses internal alerts; public optionally mentions `DISCORD_MENTION`.
Email is one notification provider for both groups, with no importance
headers. The T3 Code webhook fires for both groups on tobias only when
`T3_WEBHOOK_URL` is set in `.env`. Each instance identifies itself; public
outages normally alert from both sites. When enabled, peer heartbeats run every
60s with 1 retry (60s) on the receiver, alerting on missing pushes within
~2–2.5min. For planned work, schedule maintenance for the affected groups on
both instances.

## Coverage

Public HTTP checks follow the hosts' Caddy configurations (omitting duplicate
aliases such as `pixel.chrissx.de` and `zerm.link`), use `HEAD` by default
(`zerm.eu` uses `GET` because jasmin rejects `HEAD`), check TLS, and reject
4xx/5xx except BUcKET, which checks `https://bucket.chrissx.de/` for its `400`
`"Use POST!"` response. Mail runs an SMTP check on port 25 (tobias only,
verifying the TLS certificate whenever the server advertises STARTTLS) and TCP
checks on 465/587/143/993; none test mail delivery. Only tobias checks Mumble
TCP at `op.chrissx.de:64738`, Home Assistant (`GET /robots.txt`), and InvenTree
(`HEAD /api/system/health/`). Jana is excluded.

## Managing

Deploy the same revision to both hosts. Restart AutoKuma after `autokuma.toml`
changes, recreate after `.env`. Filenames are monitor IDs, so renames and
monitor type changes delete and recreate monitors (dropping history and
status-page membership). Update status pages after deletions, renames, or type
changes.
Check the monitor mounts before starting AutoKuma. Missing files cause
deletion. UI edits to managed objects are overwritten.

The two `group.toml` files assign notification providers. New channels need
a notification file, credentials, and an entry in the relevant group list.
Individual checks have no notification providers. Monitor groups do not manage
the status page layout.

Templates mix AutoKuma Tera (credentials) with Kuma Liquid (content);
`applyExisting = false` avoids endless notification updates.

Create the `status` status page manually per instance with the same slug and
domain, public monitors only. Its groups need numeric monitor IDs, so it stays
UI-managed. Keep alert groups and any peer monitors off it, especially the
sender with the token.

Before relying on alerts, test each notification, trip a temporary failing
monitor per priority. If peer monitoring is enabled, pause the peer sender for
three minutes. Back up the volumes before upgrading either image.
