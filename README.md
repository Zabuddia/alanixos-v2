# alanixos-v2

NixOS configurations for Alan's computers.

## Design

- Host files compose reusable profiles, user capabilities, network modules, and services.
- Shared facts have one source of truth instead of being copied between hosts.
- Services are private by default and are exposed only when their module says so.
- Physical LAN addresses are assigned by DHCP. NetworkManager handles most interfaces, and the home server uses the native wireless module for its Broadcom adapter.
- WireGuard addresses identify machines on the private overlay and do not depend on their current LAN.
- System and user configuration is expressed through Nix; persistent runtime state is documented separately.
- Secrets are encrypted per host with SOPS and are decrypted only on the target machine.
- Hardware configuration stays with the physical computer; roles and reusable behavior stay in modules.

## Hosts

| Host | Purpose | Configured functionality |
| --- | --- | --- |
| `alan-main-server` | Private-network hub and primary server | Public web applications, email, XMPP, TURN, Caddy, WireGuard hub, Cloudflare DDNS, headless VNC desktop |
| `alan-ai-server` | AI, GPU, media, and gaming system | Local model APIs, OpenClaw, speech services, headless VNC desktop, gaming, Tor, Sunshine |
| `alan-framework-laptop` | Primary portable computer | Desktop, development, documents, graphics, gaming, media, disc tools, printing, Tor, Sunshine, laptop power management |
| `alan-home-server` | Home-automation server | Home Assistant, local-device discovery, administration desktop, laptop hardware management |
| `alan-bitcoin-node` | Headless Bitcoin infrastructure | Bitcoin Core, Fulcrum, Mempool, Tor and onion services, console and SSH |
| `alan-backup-server` | Backup and disc-ingest server | Administration desktop, bulk disk mount, and disc tools |
| `alan-tv-pc` | Alan's living-room computer | Automatic desktop login, controller shortcuts, AirPlay, media, disc tools, gaming, and Sunshine |
| `randy-main-server` | Randy's primary server | Administration desktop, video generation |
| `randy-tv-pc` | Randy's living-room computer | Automatic desktop login, controller shortcuts, AirPlay, TVHeadend, gaming, and Sunshine |
| `randy-lenovo-laptop` | Randy's portable computer | GNOME desktop, Randy's applications, AI apps, virtual machines and Waydroid, printing, laptop power management |

### Fresh installation

1. Make a checkout of this repository available in the installer. Pick the host output for the target. To add a machine, add its host directory and flake output, assign a unique WireGuard address and keypair in the inventory, and create its encrypted secrets document using the intended age recipients. Keep the host age identity available through a secure channel and the SSH private key on your administration device.
2. Boot the NixOS installer in UEFI mode. Identify the OS disk by model and serial before partitioning. Mount its new root at `/mnt` and its EFI system partition at `/mnt/boot`. Leave data disks out of partitioning and formatting.
3. With only the installation filesystems mounted below `/mnt`, run `sudo nixos-generate-config --root /mnt`. Copy the generated hardware configuration into `hosts/<host>/hardware-configuration.nix` in your working copy and review the root and boot entries. Keep intentionally managed data mounts in their host modules.
4. Transfer the matching age identity securely into the target root. With the identity available as `/secure/path/host-age-key.txt` in the installer, run:

   ```bash
   sudo install -D -o root -g root -m 0600 /secure/path/host-age-key.txt /mnt/var/lib/sops-nix/key.txt
   ```

5. Run the installer from the repository checkout, substituting your host name. The explicit `path:` reference includes a newly created host directory even before Git tracks it.

   ```bash
   sudo nixos-install --flake "path:$PWD#<host>"
   ```

6. Boot the new system and verify console login, SSH, network access, and any expected data mounts. Test SSH from your administration computer before relying on it for remote-only access. WireGuard peers require the hub to be online. Save the generated hardware configuration to your configuration repository so later rebuilds use it. Repeat per host with that machine's hardware configuration and age identity.

SSH checks two identities during a connection:

- Your **client key** proves that you can log in to an enrolled account. The private half stays on the computer you connect from. Each receiving computer authorizes the public half through `users/peer-client-keys.nix`.
- The remote machine's **host key** proves which computer you reached. Each machine generates its own host key. Your SSH client remembers the public half in `~/.ssh/known_hosts`. After a clean install, check a changed host fingerprint on the target's local console before accepting it.

For one administration laptop, one passphrase-protected client key can cover all your servers. If you administer from two devices, generate a key on each and authorize both public halves so you can revoke either device independently. To rotate a key, add the new public key alongside the old one, apply the config, and test a fresh connection with the new private key before removing the old public entry. The private key stays on the originating device. WireGuard and SOPS use separate keys.

### SSH between hosts

`users/peer-client-keys.nix` lists the hosts that share SSH access. `users/buddia.nix` authorizes them for `buddia`, and `users/waffleiron.nix` authorizes them for `waffleiron` on Randy's laptop. Each enrolled key works wherever the destination's SSH port is reachable, including over WireGuard and on a LAN. Since `buddia` and `waffleiron` have passwordless sudo, a process that can use a host's SSH client key can also administer the other enrolled hosts. This includes OpenClaw on the AI server once its key is available to `buddia`.

SSH from `buddia` defaults to `waffleiron` on `randy-lenovo-laptop`, and SSH from `waffleiron` defaults to `buddia` on the other hosts. Peer hostnames resolve to WireGuard addresses by default. For a direct LAN connection, use `ssh -o HostName=<LAN-IP> -o HostKeyAlias=<peer-hostname> <peer-hostname>` to keep the peer's SSH identity settings and verify its known host key.

To enroll a host, sign in as its regular user (`waffleiron` on Randy's laptop, `buddia` elsewhere) and run `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_wireguard -C "$USER@$(hostname)"`. SSH uses this dedicated key for NixOS peer hostnames and also supports `buddia`'s existing `~/.ssh/id_ed25519` key. Copy only the `.pub` file's contents into the host's entry in `users/peer-client-keys.nix`, then apply the configuration on the receiving hosts through the Framework or a local console. Test with `ssh <destination-hostname> hostname` from the enrolled source.

The configured hostname identifies the machine in SSH, WireGuard, and flake commands.

## Composition

`flake.nix` creates every `nixosConfigurations.<hostname>` output through the same builder. A host normally imports modules in this order:

1. Its generated hardware configuration and any hardware-specific fixes.
2. Private networking from `network/`.
3. Reusable operating-system capabilities from `profiles/`.
4. Only the services that should run on that host.
5. The user account and required application capabilities from `users/`.

Host files should contain facts unique to that machine, such as its role, time zone, swap size, hardware groups, and selected capabilities. Shared implementation belongs in a profile, network module, user module, or service module.

## Layout

- `hosts/<hostname>/`: host composition, generated hardware configuration, and hardware-specific behavior
- `profiles/`: reusable operating-system capabilities such as desktop, laptop, gaming, and printing support
- `network/site.nix`: the public DNS zone used by every published hostname
- `network/wireguard/`: WireGuard implementation and the authoritative peer inventory
- `network/tv-media.nix`: addresses and port shared by the TV media service and its clients
- `users/`: declarative accounts and groups
- `users/<name>/`: application capability groups selected by hosts
- `users/<name>/apps/`: applications that have their own configuration
- `services/`: reusable system services selected explicitly by hosts
- `secrets/hosts/`: SOPS-encrypted secrets readable only by the administrator and intended host
- `.sops.yaml`: secret-file recipient rules
- `flake.nix`: inputs, the shared host builder, and the host list
- `flake.lock`: exact dependency revisions used for reproducible evaluation

## Profiles and applications

`profiles/base.nix` supplies common Nix, boot, locale, NetworkManager, firewall, SSH, and command-line administration settings.

`profiles/desktop/default.nix` supplies Sway, greetd, Thunar, removable-media support, fonts, Polkit authorization, and VNC over WireGuard. Audio, Bluetooth, gaming, controller support, and printing are separate capabilities. The regular OpenSSH agent handles SSH keys.

`profiles/gnome.nix` is the alternative for hosts that use GNOME instead of Sway. GNOME supplies its own login screen, audio, Bluetooth, and power profiles. Randy's account and GNOME layout live in `users/waffleiron.nix` and `users/waffleiron/`.

Home Manager owns Buddia's shell, Git configuration, user applications, and Sway settings. NixOS starts the OpenSSH agent through `users/buddia.nix`. Applications with their own settings live under `users/buddia/apps/`. Package collections are grouped by purpose under `users/buddia/`.

The main server, Framework laptop, home server, and TV PC include Ungoogled Chromium configured for Wayland.

The Framework laptop and home server join `OpenWrt` automatically after their host age keys are installed. Each host's SOPS file contains its encrypted Wi-Fi key. The Framework laptop uses a NetworkManager profile, and the home server uses the WEXT backend for its Broadcom adapter.

The Sway bar uses Home Manager's default i3status configuration and hides the battery item on machines without a battery. Physical desktops use SwayOSD for volume key feedback. It also shows brightness when the backlight keys are pressed on the Framework laptop or home server.

All six Alan desktop hosts use the same Home Manager VSCodium module. It installs Nix IDE and Markdown All in One into the default profile.

Users are immutable with `users.mutableUsers = false`. Buddia's password hash is decrypted before account creation, so account changes must be made through this repository.

## Services

### Main-server applications

`services/web-apps/` contains the application configurations built on native NixOS modules. The main server imports the shared bundle through `services/web-apps/default.nix` and selects Roundcube separately alongside the mail server.

Every application listens only on loopback. Its backend port is therefore unavailable through the physical LAN, WAN, and WireGuard. Caddy is the single network-facing web entry point on TCP ports `80` and `443`; trusted WireGuard peers can reach the same HTTPS frontends as WAN clients, but cannot bypass Caddy to reach application backends. Caddy provides automatic HTTPS, HTTP-to-HTTPS redirects, forwarded request headers, and WebSocket proxying.

| Application | Purpose | Public URL |
| --- | --- | --- |
| Alanix Blog | Published photo journal | `https://blog.fifefin.com` |
| Alanix Sports | Sports scores, schedules, and game statistics | `https://sports.fifefin.com` |
| Audiobookshelf | Audiobooks and podcasts | `https://audiobookshelf.fifefin.com` |
| dufs | Personal files over the web and WebDAV | `https://dufs.fifefin.com` |
| Forgejo | Git repository hosting | `https://forgejo.fifefin.com` |
| Homebox | Household inventory | `https://homebox.fifefin.com` |
| Immich | Photos and videos | `https://immich.fifefin.com` |
| Invidious | Alternative YouTube interface | `https://invidious.fifefin.com` |
| Jellyfin | Movies, television, recordings, and video | `https://jellyfin.fifefin.com` |
| Navidrome | Music streaming and Subsonic API | `https://navidrome.fifefin.com` |
| Open WebUI | Browser interface for the local AI models | `https://openwebui.fifefin.com` |
| Radicale | CalDAV calendars and CardDAV contacts | `https://radicale.fifefin.com` |
| Roundcube | Browser access to the mail server | `https://roundcube.fifefin.com` |
| SearXNG | Private metasearch | `https://searxng.fifefin.com` |
| Vaultwarden | Bitwarden-compatible password manager | `https://vaultwarden.fifefin.com` |

Each application module owns its hostname, local port, and Caddy route. `services/ddns.nix` takes the web hostnames directly from Caddy and merges them with the DNS entries supplied by the WireGuard, mail, and XMPP modules. `services/web-apps/reverse-proxy.nix` contains shared Caddy settings and firewall ports. Per-request access logs are disabled because applications such as Jellyfin can place authentication tokens in request URLs. Caddy's operational service messages remain in the journal.

Alanix Blog serves published posts and the private editor at `https://blog.fifefin.com`. AdGuard resolves the hostname to the hub's tunnel address for WireGuard clients and the hub itself; other clients receive its public address. Caddy grants editor and import access only to connections from the WireGuard subnets to the hub's tunnel address. The hub firewall rejects packets claiming tunnel source addresses on other network interfaces, apart from local loopback traffic. Local editing is also available on port 8586, including via an SSH tunnel (`ssh -L 8586:127.0.0.1:8586 alan-main-server`). The journal stores Markdown and media on the bulk disk at `/srv/bulk/alanix-blog`, bind-mounted into `/var/lib/private/alanix-blog` for the service. The service requires that mount before starting, and Restic backs up the bulk directory directly. Server-side Blogger archives can be placed in its `imports/` subdirectory. The optional Immich album picker uses the SOPS-managed `alanix-blog-immich-key` runtime credential.

Open WebUI uses LiteLLM on `alan-ai-server` and SearXNG on the same main server. Immich uses its NixOS-managed local PostgreSQL, Redis, and machine-learning services. Invidious uses its NixOS-managed local PostgreSQL database.

Invidious uses Invidious Companion for YouTube stream retrieval. `invidious-companion.nix` packages the official prebuilt release using a GitHub asset ID and SHA-256 hash and runs it as a hardened systemd service. It listens on `127.0.0.1:8282` and stores its disposable player-script cache in `/var/lib/invidious-companion`. SOPS decrypts the shared key and Invidious session HMAC key at activation outside the Nix store. Updating Companion requires replacing the release asset IDs and hashes for both supported architectures.

The operating system, NixOS modules, and Home Manager track the 26.11 release. Applications use stable packages where practical, with selected overrides from unstable.

Application accounts remain in the applications' own databases. Public registration is disabled for Forgejo, Homebox, Invidious, Open WebUI, and Vaultwarden. A fresh installation must initialize its first application accounts before WAN exposure, using the application's administration command or a temporary registration setting as appropriate. This prevents an Internet visitor from claiming a fresh instance's initial administrator account. Vaultwarden receives its public domain declaratively and uses Caddy's trusted HTTPS for browser Web Crypto support.

To initialize a fresh instance, keep the router's public HTTP and HTTPS forwarding closed or blocked until the administrator accounts are set up. Use each application's supported bootstrap procedure. For example, Open WebUI can create its initial administrator from runtime environment variables, and Forgejo provides an admin user creation command. Changing registration settings during private setup can also work where supported. Once the correct accounts exist and public registration is disabled, restore public forwarding.

Jellyfin transcodes on the AMD GPU through VA-API. The transcoding settings are declared in `services/web-apps/jellyfin.nix` and rewrite `encoding.xml` on every start, so change them there rather than in the dashboard. Libraries and Live TV are kept in Jellyfin's database. On a fresh installation, set them up once in **Dashboard**:

1. Under **Libraries**, add `Movies` (type Movies, `/srv/bulk/media/movies`), `Shows` (type Shows, `/srv/bulk/media/shows`), `Videos` (type Home Videos and Photos, `/srv/bulk/media/videos`), and `Recordings` (type Home Videos and Photos, `/srv/bulk/jellyfin/recordings`).
2. Under **Live TV**, add an HDHomeRun tuner at `192.168.10.105`, then set the recording path to `/srv/bulk/jellyfin/recordings`.

Radicale and dufs are the exceptions because they have no account-management interface. Their `buddia` accounts and passwords are declared through SOPS. Radicale's rights restrict users to their own collections, and dufs gives `buddia` full access to its folder. SearXNG has no user accounts.

`hosts/alan-main-server/storage.nix` declares the optional bulk disk. Once it is mounted, `bulk-storage.service` creates the directories and applies their permissions before Audiobookshelf, Jellyfin, Navidrome, Immich, or dufs starts. Audiobookshelf, Jellyfin, and Navidrome share `/srv/bulk/media`. Jellyfin records Live TV in `/srv/bulk/jellyfin/recordings`, and Immich stores photos and videos in `/srv/bulk/immich`. dufs serves `/srv/bulk/dufs`, owned by `buddia:users` with private directory and file modes (`2770` and `0660`). dufs uses `UMask=0007` so new files respect those permissions. Service databases and other mutable application state remain under their native `/var/lib` locations.

To edit the files served by dufs in Thunar, press **Ctrl+L** and open `sftp://buddia@alan-main-server/srv/bulk/dufs`. Thunar uses your existing SSH login over WireGuard. Add the folder to Thunar's **Places** sidebar as a bookmark for quick access. Thunar saves the bookmark as a local preference.

`services/syncthing.nix` shares the full dufs directory with the Framework laptop at `~/dufs`. Syncthing uses direct connections over WireGuard. The server retains up to ten versions of files replaced or deleted by a sync peer under `/srv/bulk/syncthing-versions/dufs`. The devices' private keys and sync databases live in `/var/lib/syncthing`. Preserve the keys to keep the same device ID on reinstall.

To add a device or folder:

1. Add the device to the WireGuard inventory if needed. For NixOS, import `services/syncthing.nix` from the host and start with a null device ID. For Android, install BasicSync or Syncthing-Fork, grant it storage access, and connect the WireGuard tunnel.
2. Put the device's Syncthing ID in `deviceIds`. Add it to the desired entries in `folders`, or add a folder with a new stable ID. Use an absolute local path for each NixOS member and `null` for Android, where you choose the local path in the app.
3. Rebuild the affected NixOS hosts. On Android, add the server's Syncthing ID with address `tcp://10.100.0.1:22000`, accept the dufs share, and choose a local folder such as `Documents/Dufs`. Open files there in Markor. The full share is stored locally on each device.

The Syncthing UI listens on `127.0.0.1:8384` on each host. To inspect the server's UI from the laptop, run `ssh -N -L 8385:127.0.0.1:8384 alan-main-server` and open `http://127.0.0.1:8385`.

All three storage servers use `/srv/bulk/media` for their local media libraries. Incoming backup destinations use `/srv/bulk/backups/<source-host>`. Each host's `storage.nix` declares its physical disk and shared directories. Services contribute their own directory rules and startup dependencies through `bulkStorage.directoryRules` and `bulkStorage.consumers`. The shared `profiles/bulk-storage.nix` module runs those rules on the mounted disk before dependent services start. Each bulk mount is optional at boot.

### Storage server backups

`services/backups/inventory.nix` defines the backup peers and schedules. `alan-main-server` sends encrypted Restic snapshots to `alan-backup-server` and `randy-main-server` nightly over the existing SSH connection through WireGuard. The incoming repositories live at `/srv/bulk/backups/alan-main-server/restic`. The shared backup module includes `/etc`, `/home`, `/root` and `/var/lib` on the system disk. Hosts select additional data and exclusions in their backup modules. PostgreSQL is dumped through the native NixOS backup service, and active SQLite databases are copied through SQLite's online backup API. Personal files, Immich originals, mail, system identity files and persistent application state are included. The raw disc-rip archives are excluded.

Restic retains every snapshot from the last 14 days, eight weekly snapshots and twelve monthly snapshots. On Sundays each receiving server checks its local repository and reads a sample of the stored data. Both repositories use the randomly generated source password in `secrets/backups/alan-main-server.yaml`, encrypted with SOPS for the storage hosts and administrator. Keep an authorized age identity and the encrypted configuration available independently of the servers. The SFTP transport uses the existing trusted SSH accounts, which can alter remote repositories.

The finished media library is managed on `alan-main-server`. Weekly rsync jobs mirror `/srv/bulk/media` to Alan backup and Randy main. The same jobs copy the ROM library to Alan backup's `/srv/bulk/games/roms` and Randy's `/srv/bulk/backups/alan-main-server/roms`. Files replaced or removed by the mirror are saved under the source's `media-versions` backup directory. Review that history and available disk space periodically.

Before the first deployment, make sure all wanted media is in the authoritative library. Verify and discard redundant files with old names before running the mirror for the first time, so the initial media history does not accumulate those duplicates. Inspect a dry run of the proposed media changes from Alan main against each receiver:

```sh
rsync -an --delete --itemize-changes /srv/bulk/media/ alan-backup-server:/srv/bulk/media/
rsync -an --delete --itemize-changes /srv/bulk/media/ randy-main-server:/srv/bulk/media/
```

Apply the configuration on all three servers before starting backups. Trigger and verify the first backups in sequence to spread the initial disk and network load. For example, on Alan main:

```sh
sudo systemctl start --no-block restic-backups-to-alan-backup-server.service
sudo journalctl -fu restic-backups-to-alan-backup-server.service
sudo restic-to-alan-backup-server snapshots
```

From Alan backup, inspect the local repository and restore a file to a scratch directory:

```sh
sudo restic-from-alan-main-server snapshots
sudo systemctl start restic-backups-from-alan-main-server.service
sudo restic-from-alan-main-server restore latest --target /var/tmp/alan-main-restore \
  --include /var/backup/postgresql/all.sql
```

To recover a service, deploy its NixOS configuration on a recovery target, stop the affected service, and restore the relevant persistent files with their original ownership. Restore the PostgreSQL SQL dump into an isolated PostgreSQL instance with the required extensions. SQLite snapshots are stored under `/run/restic-backups-to-<destination>/sqlite/` in the backup tree, followed by each database's original absolute path. Restore those files onto the stopped service's database paths and remove stale SQLite journal files before starting it. Restore Immich's storage and its database from the same snapshot. Test each recovery before relying on it.

Use `systemctl list-timers --all` and `systemctl --failed` to check scheduled jobs. To add another storage server, enroll its SSH identity and host key, add its backup routes to the backup inventory, include it in the intended SOPS recipient rules, and provide its own encrypted repository password and host backup module.

### Mail and Roundcube

`services/mail.nix` uses the matching NixOS Mailserver release for Postfix, Dovecot, Rspamd, and DKIM signing. The mailbox starts empty. Log in as `buddia@fifefin.com` with the existing mail password. `abuse@`, `admin@`, `alan@`, `fife.alan@`, and `postmaster@` at the same domain deliver to that mailbox. The password hash is encrypted with SOPS.

`services/web-apps/roundcube.nix` uses the native Roundcube module. Caddy serves the public HTTPS site and forwards requests to its loopback nginx/PHP backend. Desktop and phone clients use `mail.fifefin.com` with TLS IMAP on TCP 993 and authenticated SMTP on TCP 465 or STARTTLS on TCP 587. Server-to-server SMTP uses TCP 25.

Mail requires router forwards for TCP 25, 465, 587, and 993 to `alan-main-server`. DDNS maintains the DNS-only A record for `mail.fifefin.com`, which is the MX target. Publish SPF for the actual sender, a DMARC policy, and the DKIM public key from `/var/dkim/fifefin.com.mail-v2.txt` at `mail-v2._domainkey.fifefin.com`. Verify receipt, submission, and authenticated delivery after deployment.

#### Outbound relay on restrictive networks

Direct delivery uses outbound TCP 25 and works best with a public IP whose provider can set its PTR to `mail.fifefin.com`. For networks that block outbound 25 or lack suitable reverse DNS, use a provider that accepts authenticated SMTP submission on TCP 587 and verifies your sending domain. Keeping the relay enabled across networks is the simplest option. If you switch between direct and relayed delivery, update the configuration deliberately and publish SPF/DKIM records that cover the route you use.

Configure `services.postfix.settings.main.relayhost` as `[smtp.provider.example]:587`, enable `smtp_sasl_auth_enable`, set `smtp_sasl_security_options = "noanonymous"`, and use `smtp_tls_security_level = lib.mkForce "secure"` for authenticated TLS to the relay. Point `smtp_sasl_password_maps` at a `texthash:` map rendered by SOPS, readable by the Postfix user with mode `0400`. The map's line contains the exact relay destination, a space, and the provider's `username:password`. Keep those credentials in SOPS and restart Postfix after rotation. Confirm that the provider accepts your sender aliases.

An outbound relay only handles outgoing mail. If inbound TCP 25 is blocked or the server is behind carrier-grade NAT, inbound delivery needs a separate public MX relay or a different connection. See the [Postfix SASL client guide](https://www.postfix.org/SASL_README.html#client_sasl).

### XMPP

`services/xmpp.nix` uses native Prosody for encrypted client connections, federation, rooms that are unlisted by default, message archives, multi-device synchronization, push notifications, and expiring file uploads. The XMPP identity is `buddia@fifefin.com`. On an empty server, provision an account with `sudo prosodyctl adduser buddia@fifefin.com`. Prosody prompts for the password and stores its hash in runtime state.

Existing accounts, rosters, and server-side message history live in Prosody's data directory. Preserve that data if you want to keep the existing account and archive. Back up Cheogram separately for its on-device history and encryption keys.

Cloudflare DDNS maintains DNS-only A records for the connection and room hosts. Publish SRV records at `_xmpp-client._tcp.fifefin.com` and `_xmpp-server._tcp.fifefin.com`, with priority 0, weight 5, target `xmpp.fifefin.com`, and ports 5222 and 5269 respectively. Forward both TCP ports to the main server for remote clients and federation. File uploads use Caddy HTTPS at `upload.fifefin.com`. Check DNS and certificates with `sudo prosodyctl check` after deployment.

### TURN for XMPP calls

`services/turn.nix` runs coturn on `alan-main-server` and has Prosody advertise `turn.fifefin.com` to authenticated XMPP clients. Cheogram can relay media through TURN when it cannot connect directly to the other device. Both services use the `turn-shared-secret` from the main server's SOPS file. DDNS maintains the public A record, which must be DNS-only in Cloudflare. Coturn updates its advertised public IPv4 mapping when the internet address changes.

Add these IPv4 forwards from WAN to the main server's reserved LAN address, `192.168.10.225`. Preserve the destination port or range exactly.

| Name | Protocol | WAN and LAN ports |
| --- | --- | --- |
| TURN | TCP and UDP | `3479` |
| TURN TLS | TCP | `5349` |
| TURN media relay | UDP | `49160–49200` |

After activating the configuration and enabling the forwards, test the relay with the same secret Prosody loads at startup. Then make a Cheogram call from cellular to a contact on a different network.

```bash
sudo systemd-run --wait --pipe \
  --property=EnvironmentFile=/run/secrets/rendered/prosody-turn \
  /run/current-system/sw/bin/prosodyctl check turn -v --ping=stun.conversations.im
```

### Daily Nostr GM

`services/nostr-gm` posts a greeting, a quote and a public-domain painting to Nostr at 09:00 from `randy-main-server`. Edit `quotes.json` and `images.json` to change the content, and `default.nix` to change the time or relays. `nostr-gm preview` prints today's post, and `nostr-gm preview 2027-01-15` prints another day's.

Nothing is posted until the account key is installed. Install it on the server; the command asks for the `nsec` and stores it encrypted for that machine:

```sh
sudo sh -c 'umask 077; mkdir -p /var/lib/nostr-gm-key && systemd-ask-password -n "nsec:" | systemd-creds encrypt --name=nsec - /var/lib/nostr-gm-key/nsec.cred'
```

Run `sudo touch /var/lib/nostr-gm/paused` to pause and delete that file to resume. Check results with `journalctl -u nostr-gm`.

`services/nostr-notes` posts to the same account at 15:00, but only when a note has been approved for that date. Notes are written, checked and approved outside this repository, and arrive in `/var/lib/nostr-notes-queue` as `YYYY-MM-DD.txt`. Without a file for the day, nothing is posted. Pause with `sudo touch /var/lib/nostr-notes/paused`, and check results with `journalctl -u nostr-notes`.

### AI stack

`alan-ai-server` imports the complete AI stack from `services/ai/`:

- `models.nix` runs the local models and LiteLLM. `model-endpoints.nix` holds the API names, ports, and advertised context limits shared by the model servers and clients. `reasoning-models.nix` selects Jarvis's reasoning model and holds the Inkling and Ornith model configurations.
- `openclaw.nix` owns the Jarvis service, workspace files, and runtime credentials. `openclaw-settings.nix` owns the gateway's models, channels, and tool configuration, including the unrestricted exec policy (`tools.exec.mode`). OpenClaw keeps any host approval overrides in its SQLite state.
- `speech.nix` provides Wyoming speech-to-text and text-to-speech services for Home Assistant.

`randy-main-server` serves the native stable-diffusion.cpp UI over WireGuard. After booting with the GPU safeguards, run `sudo systemctl start stable-diffusion` and open `http://randy-main-server:18080`. Unload the current model before switching. Select **FastWan 2.2 TI2V 5B** or **HunyuanVideo 1.5 T2V 480p Q4_K_M** with **Apply recipe defaults** enabled, click **Load models**, then enter a prompt and generate. All peers with access can change the loaded model. Download results you want to keep.

To change models, edit the presets list in `hosts/randy-main-server/stable-diffusion.nix`. Each preset supplies model files and an sd-server recipe. To reuse the service, import `services/ai/stable-diffusion.nix` and set `services.stable-diffusion` as in Randy’s configuration. Choose the dedicated GPU by PCI address. Startup defaults to automatic. Systemd mounts the weights and recipes read-only inside the service, so the catalog needs no second copy. Recipe IDs and model paths must be unique. The UI builds from the same source as sd-server. When updating stable-diffusion.cpp, refresh the pnpm dependency hash in `services/ai/sd-webui.nix` if the lockfile changes.

OpenClaw comes from the shared unstable input. Its version follows that input when the lock file is updated. The flake permits the package specifically because Nixpkgs marks OpenClaw insecure.

The enabled model services on `alan-ai-server` are:

| Service | Purpose | Port |
| --- | --- | --- |
| Qwen 3.8 27B | Vision and image understanding | `8086` |
| Inkling 2 Mini Q5_K_M | Jarvis reasoning and tool use | `8088` |
| Qwen3 Embedding 4B | OpenClaw semantic memory | `8082` |
| Whisper Small | OpenAI-compatible audio transcription | `8085` |
| LiteLLM | One OpenAI-compatible endpoint for the local models | `4000` |
| Wyoming Piper | Home Assistant text-to-speech | `10200` |
| Wyoming Faster Whisper | Home Assistant speech-to-text | `10300` |

The model services use Vulkan acceleration and run as the unprivileged `llm` system user. Model downloads and caches remain under `/var/lib/llm`; the Wyoming services keep their downloaded models in their systemd state directories. Services bind to the machine so WireGuard peers can use them, but the normal firewall does not expose them on physical network interfaces. Because `wg0` is intentionally trusted, every WireGuard peer can reach these ports.

LiteLLM, Piper, and faster-whisper use their native NixOS modules. The llama.cpp and whisper.cpp units remain custom because the server runs several independently configured model processes that do not fit a single-instance module.

OpenClaw runs as a lingering user service owned by `buddia`. Its gateway listens on port `18789` and requires the SOPS-managed gateway token. The browser UI also requires device pairing in a secure context. To open it remotely, run `ssh -L 18789:127.0.0.1:18789 buddia@alan-ai-server` over WireGuard and browse to `http://127.0.0.1:18789`. For LAN setup, use the server's LAN address in the SSH command. Telegram is restricted to Alan's configured Telegram account. Its Home Assistant MCP connection targets `alan-home-server` over WireGuard.

OpenClaw uses a dedicated headless Chromium profile for browser automation and cleans up idle tabs. Its web-search tool reaches SearXNG through Caddy at `https://searxng.fifefin.com`. Open WebUI runs on the same host as SearXNG and uses its loopback endpoint.

Jarvis intentionally has unrestricted gateway-host command execution. Its requested policy and local approval file both use full execution without prompts. Because it runs as `buddia` and Buddia has passwordless sudo, Jarvis can effectively administer the entire AI server. This is an explicit trust decision, not an accidental default.

There is no custom model dashboard. Standard service inspection keeps the implementation smaller:

```bash
systemctl status ai-reasoning ai-qwen-vision ai-embeddings ai-whisper litellm
systemctl status wyoming-piper-english wyoming-faster-whisper-english
journalctl -fu ai-reasoning
systemctl --user status openclaw-gateway
journalctl --user -fu openclaw-gateway
openclaw models list
openclaw channels status --probe
openclaw browser --browser-profile openclaw status
```

The first service start downloads the configured models and can take substantial time and storage. Rebuilds reuse the persistent downloads.

To switch Alan's reasoning model back to Ornith, change the selection at the end of `services/ai/reasoning-models.nix` to `models.ornith` and rebuild `alan-ai-server`. The same reasoning service, LiteLLM endpoint, and Jarvis configuration follow the selection. Previously downloaded GGUF files remain in the persistent cache.

The llama.cpp units declare the Hugging Face repositories and filenames. Their service processes download missing files into the persistent cache when started. A system build can run on a separate build machine without downloading the models. Activation can start or restart the services and thereby trigger a runtime download.

### Home Assistant

`services/home-assistant.nix` provides the home-automation core on `alan-home-server`. `services/home-assistant/openclaw-voice.nix` packages the OpenClaw Voice Assistant integration at a pinned release. The host's `zigbee.nix` supplies serial permissions and startup ordering for its ZBT-2 coordinator. Home Assistant keeps device registries, history, dashboards, credentials, and UI-managed integrations under `/var/lib/hass`.

The module includes the dependencies for the standard dashboard, Bluetooth, ESPHome, local calendars and task lists, MCP, MQTT clients, Piper, system monitoring, Wake-on-LAN, Wyoming, and ZHA. Including an integration makes it available; integrations still requiring credentials or device selection are configured through Home Assistant's UI and retained in its runtime state.

Use `http://alan-home-server:8123` from WireGuard. Voice Preview Edition uses `http://192.168.10.212:8123` on the home Wi-Fi, including when it fetches spoken audio. Reserve `192.168.10.212` for `alan-home-server` on the router. `hosts/alan-home-server/home-assistant-lan.nix` sets the local URL and limits access on `wlp3s0` to the home IPv4 subnet and that destination address. Avahi provides local discovery for devices with DHCP addresses.

#### Local Assist setup

1. Under **Settings → Devices & services**, add **Wyoming Protocol** twice. Use host `alan-ai-server`, port `10300` for Faster Whisper and port `10200` for Piper. Home Assistant reaches both endpoints over WireGuard.
2. Under **Settings → Voice assistants**, add an English assistant named **Home Local**. Select **Home Assistant** as the conversation agent, **Faster Whisper** for speech-to-text, and **Piper** for text-to-speech. Select it on the Voice Preview Edition device under **ESPHome**. If the device needs onboarding, use the Companion app and join it to the home 2.4 GHz Wi-Fi.
3. In **Zigbee Home Automation**, add the lights using their pairing modes. The ZBT-2 coordinator is selected through the integration. If a light appears as a switch, make a **Change device type of a switch** helper with type **Light**. Name the exposed light entities **Living Room Light** and **Hallway Light**. Assign the lights and Voice PE to their physical areas and expose the lights to Assist. Keep the underlying switches out of Assist exposure.
4. Test a named light and then **Turn off all lights** in the Assist text box. Repeat a named command on Voice PE to verify the microphone, transcription, and spoken response.

#### Connect Home Assistant and Jarvis

1. For **Assist → Jarvis**, add **OpenClaw Voice Assistant** in **Devices & services**. Use host `alan-ai-server` and port `18789` with **Use SSL** disabled for the direct WebSocket connection over WireGuard. Enter the existing `openclaw-gateway-token`. When prompted, run `openclaw devices list` on `alan-ai-server` as `buddia`, approve the matching Home Assistant request with `openclaw devices approve <request-id>`, and submit the pairing page again. Choose agent `jarvis` and use a session named `home-assistant` to keep voice history separate.
2. Add a second English assistant named **Jarvis**. Select the OpenClaw conversation agent, enable **Prefer handling commands locally**, and select the same speech providers as **Home Local**. Keep **Home Local** available for troubleshooting. Try a named light command and a general question such as **What can you help me with?** before selecting **Jarvis** on Voice PE.
3. For **Jarvis → Home Assistant**, add the **Model Context Protocol** server integration. In Home Assistant, create a long-lived access token under **Profile → Security**. A dedicated non-administrator account can use the device-control endpoint. Store the token as `home-assistant-openclaw-token` in `secrets/hosts/alan-ai-server.yaml` using SOPS and rebuild `alan-ai-server`. OpenClaw uses `/api/mcp/assist` over WireGuard. Run `openclaw mcp probe home-assistant` on the AI server, then ask Jarvis in Telegram whether the living room light is on. Reissue the token if you recreate the Home Assistant account or instance.

#### Back up Home Assistant state

Under **Settings → System → Backups**, set up encrypted backups and keep a copy off `alan-home-server`. Store the emergency kit separately. Test recovery on a spare Home Assistant instance before depending on the backup. Rebuild the NixOS configuration as part of recovery so Nix installs the pinned packages and custom component. Verify device names, the two Wyoming entries, voice pipelines, OpenClaw pairing, and MCP after restoring.

No MQTT broker is enabled. The MQTT integration is present, but any future broker should use declarative users and credentials instead of accepting anonymous read/write access to every topic.

### Bitcoin node

`services/bitcoin-node.nix` scopes nix-bitcoin to `alan-bitcoin-node` and enables:

- Bitcoin Core with `txindex` and Tor-enforced networking
- Fulcrum as the private Electrum server
- Mempool as the block explorer
- Bitcoin Core, Fulcrum, Mempool, and SSH onion services
- automatic generation of service credentials outside the Nix store
- `buddia` as the nix-bitcoin operator

The blockchain, indexes, generated credentials, and Tor identities are persistent runtime state. A fresh node generates new credentials and Tor identities, then downloads and indexes the blockchain from the beginning.

### VNC over WireGuard

Connect your VNC client to the host's WireGuard address on TCP port `5900`. For the main server, use `alan-main-server` as the host and `5900` as the port, or `10.100.0.1` if the client has no hostname mapping. In clients that accept `host:port`, enter `alan-main-server:5900`. WayVNC binds only to the host's WireGuard address, and the systemd user service restarts it if it exits. WireGuard supplies encryption and peer authentication. Any trusted peer can control the running desktop because there is no separate VNC password.

`alan-main-server` and `alan-ai-server` start Sway with a virtual display at boot. The other desktop hosts share their physical Sway session after login. `alan-tv-pc` and `alan-home-server` log in automatically. On other physical desktops, log in locally first. WayVNC shares one output at a time. On the target, use `wayvncctl output-list` to list outputs and `wayvncctl output-set <name>` to switch. Use `systemctl --user status wayvnc` to inspect the session service.

### Sunshine

`services/sunshine.nix` installs the Sunshine game-streaming service on selected hosts. It is not started automatically. Its Web UI password comes from the host's SOPS document and is reapplied before every start. WireGuard is trusted by the firewall, so Sunshine does not open its ports on every physical network interface.

### TV desktop

Both TV PCs sign Buddia into an empty Sway desktop. The shared TV profile includes Ungoogled Chromium and VSCodium.

The 8BitDo Ultimate 2 uses the TV's Xbox-style AntiMicroX profile. The left stick moves the pointer, A and B click, X opens Dolphin, Y opens Steam Big Picture, and the left and right triggers open RetroArch and Kodi. Hold the right bumper for precision pointer movement and use X or Y to open Ryubing or Heroic. Push the left stick to toggle the on-screen keyboard, or the right stick to open the launcher. A physical keyboard can also launch Kodi with Super+Ctrl+O and Steam Big Picture with Super+Ctrl+G. In Dolphin, desktop controls stay active in the library and settings. Starting a game hands control to Dolphin. Press the center Guide button to stop the game and return to the library without a confirmation prompt.

Sway hides the pointer after one idle second except in Steam games, which manage their own cursor. Steam, Heroic, and Steam games open fullscreen. The controller shortcut launches RetroArch fullscreen. Eden and Ryubing keep desktop controls in the library. During a Ryubing game the Guide button sends Escape.

For real Wii Remotes, set the Mayflash DolphinBar to mode 4. Press **SYNC** on the bar and then the red **SYNC** button on the remote. Repeat for each remote. Skip the desktop Bluetooth pairing dialog. Select **Real Wii Remote** for each player in Dolphin. The TV profile enables continuous scanning and grants Dolphin access to the bar. If the bar was plugged in during the first rebuild, reconnect it once to apply the device permissions.

Kodi uses its native joystick add-on and a preconfigured button map for the 8BitDo Ultimate 2 in Xbox mode. UxPlay advertises each receiver as `Alan TV` or `Randy TV` on the local network.

On `alan-tv-pc`, Kodi leaves HDMI-CEC disabled so `cec-client` can use the Pulse-Eight adapter. Sound goes to the TV over HDMI. WirePlumber disables the motherboard's onboard audio, which has nothing connected, so HDMI is always the default output. Keyboard and remote volume keys change the system volume in every app.

Kodi's add-ons are installed through Nix:

- On `randy-tv-pc`, **TVHeadend** (`pvr.hts`) connects to the local TVHeadend container on `127.0.0.1`. The container starts when the Hauppauge tuner appears and keeps its channel configuration in `/var/lib/tvheadend`.
- On `alan-tv-pc`, **HDHomeRun** (`pvr.hdhomerun`) finds the tuner on the LAN by itself and provides Live TV with SiliconDust's guide. It needs no settings. Discovery replies from the tuner at `192.168.10.105` are allowed through the firewall, so keep that address reserved on the router.
- **Invidious** defaults to `https://invidious.fifefin.com` instead of a random public instance. The add-on has no account sign-in, so it browses and plays without an account.
- **Jellyfin** needs a one-time sign-in. Open the add-on, enter the server `https://jellyfin.fifefin.com`, sign in as `buddia`, and choose which libraries to sync. The add-on keeps its server and login in its own data, outside Nix.

If Kodi shows an add-on as disabled, enable it once under **Add-ons > My add-ons**.

#### Jarvis TV and Kodi

`alan-tv-pc` runs the media control service alongside its Sway session. The service uses the Pulse-Eight adapter for TV power and Kodi's loopback JSON-RPC socket for playback. It listens on the TV PC's WireGuard address. Only `alan-home-server` can query or change the TV and Kodi switches, and only `alan-ai-server` can send playback requests. Home Assistant also has a Kodi media player for playback controls and now-playing state. It uses Kodi's password-protected web server, which the firewall only allows over WireGuard. Kodi's own HDMI-CEC support stays disabled, so exiting Kodi never turns off the TV.

1. Apply the configuration on `alan-tv-pc`, `alan-home-server`, and `alan-ai-server` in that order. If the TV PC is already logged in and the media service did not start on rebuild, run `systemctl --user start tv-media-control` on that PC. Restart `openclaw-gateway` as `buddia` on the AI server after applying the configuration so Jarvis reads the new instructions.
2. In Home Assistant, open **Settings → Devices & services → Entities**. Find `switch.tv` and `switch.kodi`, assign both to the room with Voice PE, and expose both under **Settings → Voice assistants → Expose**. Add **Cody** as an alias if that is how Whisper transcribes Kodi. Test both switches from the dashboard before trying voice.
   For the media player, enable **Settings → Services → Control → Allow remote control via HTTP** in Kodi with authentication and a password, keep **Allow remote control from applications on this system** enabled for the control service, then add the **Kodi** integration in Home Assistant with host `10.100.0.7`, port `8080`, user `kodi`, and that password. Expose `media_player.kodi` the same way.
3. For movies and shows, use the Jellyfin add-on in Add-on mode and sync the desired libraries into Kodi. Jarvis plays those synced entries. YouTube playback uses Kodi's Invidious add-on and the configured Invidious instance.
4. With the TV PC already awake, try **Turn on the TV**, **Turn off Kodi**, **Play the movie The Incredibles from Jellyfin on Kodi**, **Play Psych season one episode three from Jellyfin on Kodi**, and **Play [video title] from YouTube on Kodi**. Playback commands turn on the TV and start Kodi as needed. On the AI server, `tv-play --help` lists the direct commands for troubleshooting.

### Games

The main server keeps the master copy of the emulator ROMs in `/srv/bulk/games/roms`, with one folder per system. `alan-tv-pc` and `alan-ai-server` each have a local copy in `~/Games/roms`, so games load from local disk. Nothing syncs these copies automatically. After adding ROMs on the server, refresh a machine's copy from your administration computer:

```bash
ssh buddia@alan-main-server 'rsync -a /srv/bulk/games/roms/ buddia@alan-tv-pc:Games/roms/'
```

Emulators keep their game folders in their own settings files. On a new machine, add these once in each emulator:

| Emulator | Game folder |
| --- | --- |
| Dolphin | `~/Games/roms/gamecube` and `~/Games/roms/wii` |
| Ryubing | `~/Games/roms/switch` |
| Azahar | `~/Games/roms/3ds` |
| melonDS | `~/Games/roms/nds` |
| RetroArch | Scan `~/Games/roms` for `nes`, `snes`, `n64`, `gb`, `gbc`, `gba`, and `genesis` |

### SSH recovery over Tor

Every NixOS host imports `services/tor.nix` through the base profile. It runs a local SOCKS5 proxy at `127.0.0.1:9050` and offers SSH through a Tor v3 onion service. Tor forwards only the onion service's SSH port to the local SSH daemon. The target and client need internet access. The WireGuard hub, its DNS server, and inbound router port forwards are unnecessary for this connection.

After activating a host, read its onion address on the host and save it in your recovery notes under its normal hostname. Keep those notes available offline.

```bash
sudo cat /var/lib/tor/onion/sshd/hostname
```

From a configured NixOS client, use the saved onion address. `HostKeyAlias` tells SSH to use the same known-hosts entry as your normal connection. If SSH has no trusted entry for that host yet, verify the fingerprint on the target's console.

```bash
ssh -o HostKeyAlias=alan-main-server buddia@<saved-address>.onion
```

Anyone who learns the onion address can reach the SSH handshake. The daemon still requires an authorized SSH key. Enrolled fleet keys can authenticate over Tor, LAN, and WireGuard. A phone needs a Tor-capable SSH setup and its own authorized SSH key to use this recovery path.

Tor keeps the onion identity under `/var/lib/tor/onion/sshd`. Preserve that private state when reinstalling if you want to keep the same address. The Bitcoin node uses the same SSH service name and keeps its separate Bitcoin Core, Fulcrum, and Mempool onion services.

### Public DNS and DDNS

`services/ddns.nix` runs only on `alan-main-server`. The native Cloudflare DDNS service checks the public IPv4 address at startup and every five minutes. It creates or updates A records for WireGuard, mail, XMPP, the public web apps, and a wildcard for the configured DNS zone. The wildcard lets future web hostnames resolve before Caddy requests their HTTPS certificates. Caddy serves only its configured hostnames. The SOPS-managed Cloudflare token needs zone read and DNS write permissions. New records are DNS-only. Verify that existing WireGuard, SMTP, and XMPP endpoints are DNS-only in Cloudflare. AAAA, MX, TXT, and SRV records are outside DDNS management. Check updates with `journalctl -u cloudflare-ddns.service`.

### AdGuard Home

The main server runs AdGuard Home with HaGeZi and AdGuard blocklists, TikTok blocking, and SafeSearch. AdGuard uses local Unbound for upstream DNS. Its DNS listener accepts WireGuard clients and the home router. The dashboard listens on `127.0.0.1:3002` and can be reached through an SSH tunnel. `services/adguardhome.nix` declares the filtering policy applied on rebuild.

For devices on the home LAN, leave the router as the DNS server advertised by DHCP and configure the router to forward ordinary DNS queries to the main server's reserved LAN address. Keep the router's local hostname overrides in place, including the WireGuard endpoint. Configure AdGuard as the router's only general upstream if all home DNS queries should be filtered. If AdGuard is offline, the router can still answer its local records, and general DNS needs the service back or a different upstream.

The NixOS WireGuard peers prefer DNS at `10.100.0.1` and retain DNS from their current network for tunnel startup or outages. Phones can use the same resolver through their WireGuard tunnel. DNS should stay on the LAN and WireGuard, with no WAN port forward for TCP or UDP 53.

## WireGuard

`network/wireguard/inventory.nix` is the single source of truth for:

- the hub host
- the virtual WireGuard subnet
- the public endpoint name and port
- every peer's stable WireGuard address and public key, with NixOS hosts in `nixosPeers` and separately configured devices in `externalPeers`

The current topology is hub-and-spoke:

- `alan-main-server` accepts connections from every peer.
- Other hosts connect only to `alan-main-server`.
- The hub forwards traffic between WireGuard peers.
- Configured NixOS peers get the final hostnames and WireGuard addresses in `/etc/hosts`.
- By default, only the WireGuard subnets are routed through the tunnel. Clients can opt into routing internet traffic through the US hub.

The addresses assigned in the inventory are virtual overlay addresses, not addresses from a home, office, or public LAN. A computer can move between physical networks without changing its WireGuard identity.

From a configured peer with the tunnel up, connect using the host name:

```bash
ssh buddia@alan-main-server
```

SSH still uses Buddia's authorized client key. To check which address the name resolves to, run `getent hosts alan-main-server`. A WireGuard client configured outside this repository needs its own host mapping or can connect directly with `ssh buddia@10.100.0.1`.

### Phone and other external peers

Generate the WireGuard keypair on the device and add only its public key and a unique tunnel address under `externalPeers` in `network/wireguard/inventory.nix`. Rebuild the hub to authorize the device. In the device's tunnel, set its own address with a `/32` prefix and DNS to the hub's tunnel address. Set the peer's public key, endpoint, and allowed subnet from the inventory, and use a 25-second persistent keepalive. The tunnel carries the private subnet and DNS, while regular internet traffic uses the device's current network.

### US internet exit

The main server enables `wireguard.exitNode.enable` and specifies its internet-facing interface. NixOS masquerades IPv4 and IPv6 traffic from WireGuard through that interface, so internet services see the home internet connection's public addresses.

For a NixOS client, set `wireguard.fullTunnel.enable = true;` in its host configuration and rebuild. The client uses wg-quick's default-route handling, with AdGuard Home as its DNS server. Leave this option disabled for ordinary split-tunnel access.

For the Fairphone, edit its WireGuard profile (or create a second profile using the same keys and addresses, with only one active at a time):

- Interface addresses: `10.100.0.10/32, fdf4:c409:51c7::10/128`
- DNS servers: `10.100.0.1`
- Endpoint: `wireguard-mobile.fifefin.com:51820`
- Allowed IPs: `0.0.0.0/0, ::/0`
- Persistent keepalive: 25 seconds

Other external devices use their own IPv4 and corresponding IPv6 address from the inventory. Keep both default routes to prevent IPv6 internet traffic from using the current local network. On Android, keep Private DNS and Chromium Secure DNS off to use AdGuard Home. To prevent traffic outside the VPN when it is disconnected, Android offers Always-on VPN and Block connections without VPN.

Compare the US exit's public IPv4 and IPv6 addresses with the client's using `curl -4 https://api64.ipify.org` and `curl -6 https://api64.ipify.org`.

The network hosting `alan-main-server` must forward these ports to the server:

- the UDP port declared in the WireGuard inventory
- TCP port `80` for certificate issuance and HTTPS redirects
- TCP port `443` for the public applications
- TCP ports `25`, `465`, `587`, and `993` for mail
- TCP ports `5222` and `5269` for XMPP clients and federation
- TCP and UDP `3479`, TCP `5349`, and UDP `49160–49200` for TURN

All forwarding rules use this router-local destination:

```text
<alan-main-server-LAN-IP>
```

That address belongs in the router's DHCP reservation and port-forward configuration, not in this repository. If the hub moves to another network, reserve its new LAN address and update that router's forwarding rule. Cloudflare DDNS updates the inventory's `endpointHost` when the public address changes.

### LAN access to the WireGuard hub

If the WAN port forward works from outside the network but LAN peers cannot reach the hub through its public address, add a local DNS override on the router. Map the WireGuard endpoint hostname to the hub's reserved LAN address. Keep the public DNS record pointed at the WAN address. Clients that use the router for DNS can then use the same declarative WireGuard endpoint on and off the LAN.

On a LAN peer, use `getent ahostsv4` with the endpoint hostname to verify that it resolves to the LAN address. Restart the peer service from the console or over LAN SSH to apply the new answer, then use `sudo wg show wg0 endpoints` and `sudo wg show wg0 latest-handshakes` to verify the connection.

## Secrets and authentication

Each host reads `secrets/hosts/<hostname>.yaml`. The encrypted files currently contain:

- the host's WireGuard private key
- Buddia's password hash
- the Cloudflare DDNS token on `alan-main-server`
- the mail login password hash on `alan-main-server`
- the TURN shared secret on `alan-main-server`
- the Sunshine Web UI password on hosts that run Sunshine
- the OpenClaw gateway token on `alan-ai-server`
- the OpenClaw Telegram bot token on `alan-ai-server`
- the Home Assistant token used by OpenClaw on `alan-ai-server`
- the Invidious Companion and session keys on `alan-main-server`
- the Radicale account password on `alan-main-server`
- the dufs account password on `alan-main-server`
- the SearXNG session key on `alan-main-server`
- the Alanix Blog Immich API key on `alan-main-server`

The matching age identity must exist at `/var/lib/sops-nix/key.txt` before a host can activate a configuration that uses secrets. This identity is bootstrap material and must be transferred securely; it is never committed to Git.

Edit a host's encrypted document with:

```bash
sops secrets/hosts/<hostname>.yaml
```

When adding a secret, declare its owner and permissions in the module that consumes it. Do not place plaintext credentials, private keys, passwords, tokens, or generated runtime secrets in Nix files.

## Declarative boundary

Nix declares the desired operating-system and application configuration, but some state cannot be regenerated safely on every rebuild:

- `/var/lib/sops-nix/key.txt` is the bootstrap identity that lets a machine decrypt its host secrets.
- Sunshine retains authorized-client pairing state after its SOPS-managed Web UI password is applied.
- nix-bitcoin generates service credentials and Tor identities on the node because committing their values would expose them.
- Local model downloads and caches under `/var/lib/llm` and `/var/lib/wyoming` are large reproducible runtime data.
- OpenClaw keeps conversations, memory, pairing information, and other mutable state under `/home/buddia/.openclaw`; its configuration and workspace instructions remain declarative.
- Home Assistant keeps device registries, history, dashboards, and UI-managed integrations under `/var/lib/hass`; Nix owns its stable base configuration and installed components.
- Main-server applications keep accounts, libraries, databases, thumbnails, indexes, and settings in their native `/var/lib` state directories. Radicale authentication and stable service settings remain declarative.
- Caddy keeps its automatically issued certificates and ACME account state under `/var/lib/caddy`; the domains and proxy routes remain declarative and the certificates can be reissued.
- Applications and services keep user data, databases, caches, indexes, and downloaded content outside the Nix store.

Treat this as persistent data, not configuration. Back it up when it is irreplaceable. Do not solve runtime state by committing generated files or secrets to Git.

## Commands

Run commands from the repository root. The `path:.` flake reference includes local files that Git does not yet track. Track new configuration files before sharing the checkout or using Git-backed references such as `.#<host>`.

The `rebuild` Bash alias runs the current-host switch command from the checkout you are in.

Format every Nix file:

```bash
nix fmt
```

Evaluate every host and flake output without building them:

```bash
nix flake check path:. --no-build
```

Run the lightweight checks locally without building any host closure:

```bash
nix build --no-link path:.#checks.x86_64-linux.{secret-schema,wireguard-inventory,public-web-routes}
```

The schema check verifies that every declared secret exists in the YAML as SOPS ciphertext. Test decryption separately with the host's age identity. The WireGuard check verifies inventory membership and rejects duplicate addresses and keys. The web check verifies that Caddy hosts use the configured DNS zone, disable access logs, and are covered by DDNS along with both WireGuard endpoint names and the mail, XMPP, and TURN hostnames.

`nix flake check path:.` builds the validation checks and every host closure. To build a single closure using its check output, run `nix build --no-link 'path:.#checks.x86_64-linux.system-HOST'`, replacing `HOST` with the host name.

Build one host without activating it:

```bash
sudo nixos-rebuild build --flake 'path:.#HOST'
```

Build and activate the configuration for the current host:

```bash
sudo nixos-rebuild switch --flake "path:.#$(hostname)"
```

Activate a named host configuration:

```bash
sudo nixos-rebuild switch --flake 'path:.#HOST'
```

Update all locked inputs, then evaluate every host before committing:

```bash
nix flake update
nix flake check path:. --no-build
```

## Adding a host

1. Choose its final descriptive hostname.
2. Create `hosts/<hostname>/default.nix` and its hardware configuration.
3. Import only the profiles, services, user, and application capabilities it needs.
4. Add the host to the map in `flake.nix`.
5. Add its stable WireGuard address and public key to `nixosPeers` in `network/wireguard/inventory.nix`.
6. Add its age recipient to `.sops.yaml`.
7. Create `secrets/hosts/<hostname>.yaml` with its WireGuard private key and password hash.
8. Run `nix fmt` and `nix flake check path:. --no-build`.
9. Build the host configuration before activating it.

## Adding functionality

- Put hardware-specific behavior under the corresponding host directory.
- Put a reusable operating-system capability under `profiles/`.
- Put a system daemon or network-facing workload under `services/`.
- Put a user application with configuration under `users/<name>/apps/`.
- Put a simple group of related user packages in a purpose-named file under `users/<name>/`.
- Keep secrets beside neither hosts nor services in plaintext; declare them in the consuming module and store their values in the host's encrypted document.
- Use neutral, factual comments to explain behavior, security boundaries, dependencies, and non-obvious settings.
