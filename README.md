# chrissx.de config files

These are most of the config files and scripts used on chrissx Media operated
infrastructure.

## Overview

```mermaid
graph LR

subgraph rosenhof["Rosenhof (cM Infra)<br/>192.168.178.0/24"]
  subgraph tobias
    subgraph dockerop[docker]
      simon
      caddytobias[caddy]
      deploymenttobias[deployment]
      dovecot
      benni -- "SASL and LMTP" --> dovecot
      murmur
      home-assistant -- 5580 --> matter-server
      inventree
      bucket
      ferdium
      kumatobias[uptime-kuma]
      autokumatobias[autokuma] -- 3001 --> kumatobias
      watchtowertobias[watchtower]
      jana -- 2333 --> lavalink
      rss2discord -- 8080 --> yt2rssffs
    end
    backup.timer
    caddytobias -- 8000 --> inventree
    caddytobias -- 8123 --> home-assistant
    caddytobias -- 8022 --> bucket
    caddytobias -- 3333 --> ferdium
    caddytobias -- 3001 --> kumatobias
  end
end

subgraph undisclosed["Undisclosed (cM Infra)<br/>192.168.180.0/24"]
  subgraph rotmain
    subgraph dockerrotmain[docker]
      matterrotmain[matter-server]
      watchtowerrotmain[watchtower]
    end
  end
end
backup.timer -- "873 via IPsec VPN" --> rotmain

subgraph falkenstein["Falkenstein (Hetzner Infra)"]
  subgraph ruby
    subgraph dockerruby[docker]
      caddyruby[caddy]
      deployment
      kinkcheck.top
      bottom.kinkcheck.top
      jasmin
      erwin
      kumaruby[uptime-kuma]
      autokumaruby[autokuma] -- 3001 --> kumaruby
      watchtowerruby[watchtower]
    end
    caddyruby -- 3001 --> kumaruby
    caddyruby -- 4321 --> kinkcheck.top
    caddyruby -- 4321 --> bottom.kinkcheck.top
    caddyruby -- 8099 --> jasmin
    caddyruby -- 8080 --> erwin
  end
end

cloudflare(cloudflare.com)
simon --> cloudflare
simon --> caddyruby

internet(Users)
internet -- "443, 80" --> caddytobias
internet -- "993, 143" --> dovecot
internet -- "587, 465, 25" --> benni
internet -- 64738 --> murmur
internet -- "443, 80" --> caddyruby
internet -- 8080 --> erwin
discord(discord.com)
jana --> discord
rss2discord --> discord

classDef docker fill:#0092e7,stroke:#000
class dockerop docker
class dockerruby docker
class dockerrotmain docker
classDef location fill:#000,stroke:#808080
class rosenhof location
class undisclosed location
class falkenstein location
classDef server fill:#222,stroke:#000
class tobias server
class rotmain server
class ruby server

click simon "https://github.com/chrissxMedia/chrissx.de.conf.sh/tree/master/simon" _blank
click caddytobias "https://github.com/caddyserver/caddy" _blank
click caddyruby "https://github.com/caddyserver/caddy" _blank
click deploymenttobias "https://github.com/chrissxMedia/deployment" _blank
click dovecot "https://github.com/chrissxMedia/chrissx.de.conf.sh/blob/master/tobias/README.md#mail" _blank
click benni "https://github.com/chrissxMedia/chrissx.de.conf.sh/tree/master/benni" _blank
click murmur "https://github.com/mumble-voip/mumble-docker" _blank
click home-assistant "https://github.com/home-assistant/core" _blank
click matter-server "https://github.com/matter-js/matterjs-server" _blank
click matterrotmain "https://github.com/matter-js/matterjs-server" _blank
click inventree "https://docs.inventree.org/en/latest/start/docker/" _blank
click bucket "https://github.com/pixelcmtd/bucket" _blank
click ferdium "https://github.com/ferdium/ferdium-server" _blank
click kumatobias "https://github.com/louislam/uptime-kuma" _blank
click autokumatobias "https://github.com/BigBoot/AutoKuma" _blank
click kumaruby "https://github.com/louislam/uptime-kuma" _blank
click autokumaruby "https://github.com/BigBoot/AutoKuma" _blank
click watchtowertobias "https://watchtower.nickfedor.com/" _blank
click jana "https://github.com/chrissxMedia/jana" _blank
click lavalink "https://github.com/lavalink-devs/Lavalink/pkgs/container/lavalink" _blank
click rss2discord "https://github.com/chrissxMedia/rss2discord" _blank
click yt2rssffs "https://github.com/chrissxMedia/yt2rssffs" _blank
click watchtowerruby "https://watchtower.nickfedor.com/" _blank
click watchtowerrotmain "https://watchtower.nickfedor.com/" _blank
click kinkcheck.top "https://github.com/chrissxMedia/KinkCheck.Top" _blank
click bottom.kinkcheck.top "https://github.com/chrissxMedia/KinkCheck.Top/tree/bottom" _blank
click jasmin "https://github.com/ZERMZeitung/jasmin" _blank
click erwin "https://github.com/chrissxMedia/erwin" _blank
click deployment "https://github.com/chrissxMedia/deployment" _blank
```

## Hardware

| Hostname    | Hardware                                    | Location    | OS                   | Status                | Cost    |
| ----------- | ------------------------------------------- | ----------- | -------------------- | --------------------- | ------- |
| ruby        | Hetzner CX23                                | Falkenstein | Debian 13            | running               | 4.9€/mo |
| tobias      | Lenovo ThinkCentre M710s                    | Rosenhof    | Debian 13            | running               | 140€    |
| rotmain     | Synology DS1821+, 8x Seagate IronWolf 8TB   | Undisclosed | DSM 7                | running               | 3500€   |
| veldenstein | Custom (Pentium G4400 based), 4x WD Red 4TB | Rosenhof    | Ubuntu Desktop 22.04 | emergency cold backup | 1000€   |

## DNS

### Internal

> [!NOTE]
> For historical reasons `tobias` is still called `op.chrissx.de`.

| Type | Name                 | Content          |
| ---- | -------------------- | ---------------- |
| A    | `op.chrissx.de`      | `192.168.178.68` |
| A    | `ppc.chrissx.de`     | `192.168.180.28` |
| A    | `rotmain.chrissx.de` | `192.168.180.41` |

### External

| Type  | Name                           | Content                       |
| ----- | ------------------------------ | ----------------------------- |
| A     | `rosenhof.chrissx.de`          | (DynDNS)                      |
| AAAA  | `rosenhof.chrissx.de`          | (DynDNS)                      |
| A     | `ruby.chrissx.de`              | `188.34.186.24`               |
| AAAA  | `ruby.chrissx.de`              | `2a01:4f8:c013:438f::1`       |
| CAA   | `chrissx.de`                   | `0 issue letsencrypt.org`     |
| MX    | `chrissx.de`                   | `10 rosenhof.chrissx.de`      |
| SRV   | `_imap._tcp.chrissx.de`        | `0 0 143 rosenhof.chrissx.de` |
| SRV   | `_imaps._tcp.chrissx.de`       | `0 0 993 rosenhof.chrissx.de` |
| SRV   | `_submission._tcp.chrissx.de`  | `0 0 587 rosenhof.chrissx.de` |
| SRV   | `_submissions._tcp.chrissx.de` | `0 0 465 rosenhof.chrissx.de` |
| CNAME | `autoconfig.chrissx.de`        | `rosenhof.chrissx.de`         |
| CNAME | `bucket.chrissx.de`            | `rosenhof.chrissx.de`         |
| CNAME | `cpm.chrissx.de`               | `ruby.chrissx.de`             |
| CNAME | `erwin.chrissx.de`             | `ruby.chrissx.de`             |
| CNAME | `ferdium.chrissx.de`           | `rosenhof.chrissx.de`         |
| CNAME | `fonts.chrissx.de`             | `ruby.chrissx.de`             |
| CNAME | `git.chrissx.de`               | `rosenhof.chrissx.de`         |
| CNAME | `ha.chrissx.de`                | `rosenhof.chrissx.de`         |
| CNAME | `inv.chrissx.de`               | `rosenhof.chrissx.de`         |
| CNAME | `lyrics.chrissx.de`            | `ruby.chrissx.de`             |
| CNAME | `mail.chrissx.de`              | `rosenhof.chrissx.de`         |
| CNAME | `media.chrissx.de`             | `ruby.chrissx.de`             |
| CNAME | `meme.chrissx.de`              | `ruby.chrissx.de`             |
| CNAME | `mumble.chrissx.de`            | `rosenhof.chrissx.de`         |
| CNAME | `new.chrissx.de`               | `ruby.chrissx.de`             |
| CNAME | `pixel.chrissx.de`             | `ruby.chrissx.de`             |
| CNAME | `porn.chrissx.de`              | `ruby.chrissx.de`             |
| CNAME | `qa.chrissx.de`                | `ruby.chrissx.de`             |
| CNAME | `screwed.chrissx.de`           | `ruby.chrissx.de`             |
| CNAME | `status-ruby.chrissx.de`       | `ruby.chrissx.de`             |
| CNAME | `status-tobias.chrissx.de`     | `rosenhof.chrissx.de`         |
| CNAME | `status.chrissx.de`            | `status-ruby.chrissx.de`      |
| CNAME | `tor.chrissx.de`               | `op.chrissx.de`               |
| CNAME | `wiki.chrissx.de`              | `ruby.chrissx.de`             |
| CNAME | `chrissx.de`                   | `ruby.chrissx.de`             |
| CNAME | `chrisxeric.de`                | `ruby.chrissx.de`             |
| CNAME | `elonisnwichser.de`            | `ruby.chrissx.de`             |
| CNAME | `emilycatgirl.de`              | `ruby.chrissx.de`             |
| CNAME | `fuxgames.com`                 | `ruby.chrissx.de`             |
| CNAME | `trains.fuxgames.com`          | `fuxgames.com`                |
| CNAME | `gock.dev`                     | `ruby.chrissx.de`             |
| CNAME | `kinkcheck.top`                | `ruby.chrissx.de`             |
| CNAME | `bottom.kinkcheck.top`         | `kinkcheck.top`               |
| CNAME | `lowlevelmusic.com`            | `ruby.chrissx.de`             |
| CNAME | `zerm.eu`                      | `ruby.chrissx.de`             |
| CNAME | `zerm.link`                    | `ruby.chrissx.de`             |
| CNAME | `www.chrissx.de`               | `chrissx.de`                  |
| CNAME | …                              | …                             |
| CNAME | `www.zerm.link`                | `zerm.link`                   |

## Software

### SSH bans on ruby and tobias

Both hosts use [SSHGuard](sshguard/) to detect SSH failures. The stock firewall
backend blocks traffic addressed to the host. Docker traffic forwarded to
containers bypasses these bans. IPv6 bans cover a `/64`. SSHGuard 2.6 also
counts failures across the prefix.

To apply the config to an existing host, run from the repository root:

```sh
sudo apt install sshguard nftables
sudo sh sshguard/install.sh
```

After `rosenhof.chrissx.de` changes address, restart SSHGuard on both hosts with
`sudo systemctl restart sshguard` to refresh the whitelist.

### ruby

[`cloud-init`](ruby/nev.yaml) automatically installs:

- Docker and Compose
- /var/deployment/conf
- /etc/docker/daemon.json
- /root/.gitconfig
- /var/kct/prod and /var/kct/bottom, owned by UID 1000
- watchtower

> We use the
> [nickfedor fork of Watchtower](https://github.com/nicholas-fedor/watchtower).

The following steps are left to the admin:

- Git key (/ghpass)
- ACME email (.env)

[`docker-compose`](ruby/docker-compose.yaml) starts the following services:

- deployment
- erwin
- jasmin
- bottom.kinkcheck.top
- kinkcheck.top
- caddy

### tobias

#### Discord Bots

The Hetzner IP ranges make it impossible to run Lavalink and `jana`'s other
("Explode API" based) YouTube services, so `jana` runs on `tobias` via
[discord-bots/docker-compose.yaml](discord-bots/docker-compose.yaml).

<!-- vim: set wrap! : -->
