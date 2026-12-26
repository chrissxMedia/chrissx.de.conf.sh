# tobias

Most of tobias runs in one Compose project.

## Setup

Use [cloud-init.yaml](cloud-init.yaml) with Debian 13 to prepare the host, then
skip step 1. It configures root access with provider-supplied SSH keys. Run the
commands below as root.

1. `git clone https://github.com/chrissxMedia/chrissx.de.conf.sh.git /var/deployment/conf`
2. Copy `.env.example` to `.env` (`chmod 600`) and fill in `ACME_EMAIL`,
   `CLOUDFLARE_API_TOKEN`, `SIMON_TOKEN`, and `INVENTREE_DB_PASSWORD`. Only
   public repositories are deployed here, so unlike ruby there is no Git key and
   no `/ghpass`.
3. For a fresh database,
   [initialize InvenTree](#initialize-an-empty-inventree-database) before
   deploying the services.
4. Go to `http://192.168.178.68:8123`, Settings > System > Network.
5. Set the external URL to `https://ha.chrissx.de`.
6. In HTTP server, enable Trust X-Forwarded-For and add Caddy's Docker network
   to Trusted proxies:
   ```sh
   docker network inspect tobias_webservices --format '{{(index .IPAM.Config 0).Subnet}}'
   ```
   Trusted proxies takes the network address, for example `172.20.0.0/16`. If
   Home Assistant logs a different untrusted proxy IP, use the subnet containing
   that IP. Confirm the HTTP settings after Home Assistant restarts.

## Backup

Create `/BACKUP_PASSWORD`, owned by `root:root` with mode `0600`, then run from
`tobias/`:

```sh
install -m 644 backup.service backup.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now backup.timer
```

## Deploy

Before starting Compose, prepare the [mail directories](#mail), including
`/var/mail/benni/aliases`, and set up [mail certificates](#mail-certificates).

```sh
install -d -m 700 -o 1000 -g 1000 /var/matter-server
docker compose run --rm --no-deps caddy caddy validate --config /etc/caddy/tobias.caddy --adapter caddyfile &&
  docker compose up -d
```

## Mail

Tobias runs [Dovecot](dovecot.conf) for IMAP and benni for [Postfix](postfix/),
[OpenDKIM](opendkim/) and sender checks. Compose mounts their configuration
read-only. After editing it, recreate the affected container with
`docker compose up -d --force-recreate --no-deps benni` or
`docker compose up -d --force-recreate dovecot` from `tobias/`.

Prepare these directories on tobias:

- `/var/mail/dovecot` contains `users.passwd` with hashed passwords and a
  Maildir for each user.
- `/var/mail/benni` contains `aliases`, one alias and its recipients per line,
  and the OpenDKIM signing key `mail.private`. Set `aliases` to `root:root` with
  mode `0644` so `postmap` can create the database and Postfix can read it. The
  container's `opendkim` user must own the key with mode `0600`.

Postfix stores queued messages in the `postfix-queue` Docker volume.

### Mail certificates

`certbot-mail` uses Cloudflare DNS validation for `mail.chrissx.de`. Give
`CLOUDFLARE_API_TOKEN` DNS edit access to the `chrissx.de` zone. Certbot stores
its state in `/var/mail/certbot`. Dovecot and benni mount only `live` and
`archive` read-only.

Run once from `tobias/` before the first deploy:

```sh
install -d -m 755 /var/mail/certbot
chmod g-s /var/mail/certbot
docker compose up -d --wait certbot-mail
install -m 644 mail-reload.path mail-reload.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now mail-reload.path
```

Certbot checks for renewal every 12 hours. After a successful renewal, its
deploy hook touches `/var/mail/certbot/mail-renewed`. The path unit triggers
`mail-reload.service` to reload Postfix and Dovecot. If either reload fails,
systemd retries both every minute until they succeed.

### Adding new users

Set `username` to the new mailbox name. Generate the password hash
interactively, then paste only the `{SCHEME}...` hash at the `Password hash:`
prompt.

```sh
cd /var/mail/dovecot
userid=$((1000 + $(wc -l <users.passwd)))
grep $userid users.passwd # double-check that the uid isn't taken
docker exec -it dovecot doveadm pw
printf 'Password hash: '
read -r hash
echo "$username:$hash:$userid:8:,,,:/home/$username:/bin/bash" >> users.passwd
mkdir $username
chown -R $userid:8 $username
docker restart dovecot
```

### Adding new aliases

```sh
echo 'bar@chrissx.de foo@chrissx.de' >> /var/mail/benni/aliases
docker exec benni bash /update-aliases.sh
```

Run the script after adding, changing or removing aliases. Direct local
recipients can also send as their aliases. Catchalls and alias chains do not
grant sending rights.

### Sending mail

Use port 587 with STARTTLS or port 465 with implicit TLS. Both require your
mailbox login. Port 25 is for incoming mail.

Both the envelope sender and the `From` address must be your
`username@chrissx.de` or an alias you may send as.

## Matter

Add the Matter integration in Home Assistant with `ws://127.0.0.1:5580/ws`. Pair
through the Companion app. Thread devices need a border router.

Keep the host, phone and devices on the same LAN with IPv6 and multicast
enabled. See the
[host networking requirements](https://github.com/matter-js/matterjs-server/blob/main/docs/os_requirements.md).

Back up the Matter data directory with its container stopped.

## Ferdium accounts

Run these commands in Bash from `tobias/`. The first start creates the database
`ferdium.sqlite` and signing keys in `/var/ferdium/`. Registration is disabled.
SMTP is not configured, so email password recovery is unavailable. Replace the
example email and password below.

```bash
docker compose up -d --wait ferdium
ferdium_email='you@chrissx.de'
ferdium_password='your-password'
ferdium_salt=$(openssl rand -base64 16)
ferdium_salt_hex=$(echo -n "$ferdium_salt" | base64 -d | od -An -v -tx1 | tr -d ' \n')
ferdium_key=$(openssl kdf -binary -keylen 64 \
  -kdfopt "pass:$(echo -n "$ferdium_password" | openssl dgst -sha256 -binary | base64 -w 0)" \
  -kdfopt "hexsalt:$ferdium_salt_hex" \
  -kdfopt n:16384 -kdfopt r:8 -kdfopt p:1 SCRYPT | base64 -w 0 | tr -d '=')
ferdium_hash='$scrypt$n=16384,r=8,p=1$'"${ferdium_salt//=}"'$'"$ferdium_key"
sqlite3 -bail /var/ferdium/ferdium.sqlite <<SQL
.timeout 5000
INSERT INTO users (username, email, password, lastname)
VALUES ('${ferdium_email%%@*}', '$ferdium_email', '$ferdium_hash', '');
SQL
```

The OpenSSL commands apply SHA-256/base64 and scrypt with Ferdium's default
parameters. `.timeout 5000` waits up to five seconds if Ferdium holds a database
write lock. To add another account, repeat the commands after `up`. In Ferdium,
select Change Server and enter `https://ferdium.chrissx.de`. Back up the data
directory, including its keys, with Ferdium stopped.

## After changing the Caddy configuration

`deployment` pulls this repository, Caddy does not notice. Restart it:

```sh
docker compose run --rm --no-deps caddy caddy validate --config /etc/caddy/tobias.caddy --adapter caddyfile &&
  docker compose restart caddy
```

## InvenTree

InvenTree stores its files in `/var/inventree/app`. PostgreSQL stores its
cluster in `/var/inventree/postgres/19/docker`.

### Initialize an empty InvenTree database

Run from `tobias/` before the first deploy of a new installation.

```sh
install -d /var/inventree/postgres
docker compose run --rm -T inventree-server invoke update --skip-backup </dev/null
docker compose run --rm inventree-server python3 src/backend/InvenTree/manage.py createsuperuser
```

## rss2discord

Create `/var/rss2discord/feeds.csv` before starting `rss2discord`:

```sh
install -d -m 700 /var/rss2discord
touch /var/rss2discord/feeds.csv
chmod 600 /var/rss2discord/feeds.csv
```

Add one feed per line with no header (`feed_url,webhook_url[,prefix]`). For
YouTube channels, point `feed_url` at the internal `yt2rssffs` service:

```text
http://yt2rssffs:8080/feeds/videos.xml?channel_id=CHANNEL_ID,https://discord.com/api/webhooks/ID/TOKEN
```

Back up `/var/rss2discord` with `rss2discord` stopped. If a restored
`history.sqlite3` fails to open, delete it and let `rss2discord` recreate it.
