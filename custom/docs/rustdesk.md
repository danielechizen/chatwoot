# RustDesk remote access

Chatwoot starts a support session from the conversation. The subscriber uses the native RustDesk client against a self-hosted `hbbs`/`hbbr` pair. The official RustDesk download does not know that server. Chatwoot generates an unattended setup script from the ID server host and public key stored for the account, then sends the subscriber a setup link.

Self-hosted RustDesk has no API that creates a one-time session. The agent asks the subscriber for the ID and the one-time password shown on the subscriber screen, then Chatwoot opens that connection in RustDesk on the agent computer. The subscriber is asked to keep RustDesk open and accept the connection.

## Run the server with Docker

Use a Linux host with a public DNS name, for example `rustdesk.example.com`. Persist the key directory. The public key is created on the first start of `hbbs`.

Copy `custom/docs/rustdesk-compose.yml` and start the pair:

```sh
mkdir -p rustdesk/data
cp custom/docs/rustdesk-compose.yml rustdesk/compose.yml
cd rustdesk
docker compose up -d
```

`network_mode: host` is the setup recommended by RustDesk on Linux. It lets `hbbs` and `hbbr` see the real client address.

Open these ports on the firewall:

| Port | Service | Use |
| --- | --- | --- |
| 21115/TCP | `hbbs` | NAT type test |
| 21116/TCP | `hbbs` | TCP hole punching and connection |
| 21116/UDP | `hbbs` | ID registration and heartbeat |
| 21117/TCP | `hbbr` | Relay |

Leave 21118 and 21119 closed unless a web client is required. Port 21114 is the Pro web console and is unused on the open-source server.

Read the public key after the first start:

```sh
cat data/id_ed25519.pub
```

Keep `data/id_ed25519` private. Clients need only the `.pub` value.

Point DNS `rustdesk.example.com` at this host. Relay traffic uses the same host on port 21117 unless a separate relay name is configured on the client. The generated scripts set both the ID server and the relay to the host saved in Chatwoot.

## Save the server in Chatwoot

1. Sign in as an administrator.
2. Open Settings → Remote access.
3. Save the ID server host, the public key, and the session expiry.
4. Confirm `FRONTEND_URL` is the public Chatwoot URL. The setup link is built from that value.

Agents receive only whether remote access is configured. The settings API returns the host, public key, and setup link to administrators.

## Configure the subscriber client

The stock client from rustdesk.com still talks to the public RustDesk network. The subscriber should run the generated setup script. That script already contains this server.

Manual setup, for a technician:

1. Install the official client.
2. Open the menu next to the ID, then Network.
3. Set ID server to the `hbbs` host.
4. Set Key to the contents of `id_ed25519.pub`.
5. Leave API empty. Relay can stay empty; the client then uses the same host on port 21117.

Unattended setup, for the subscriber:

1. In the conversation, the agent clicks Remote access, then Send client setup.
2. The subscriber receives the Windows, Linux, and macOS script links. Each script already contains the encoded config string for this account.
3. The script downloads the current official client, installs it, and runs `rustdesk --config` with that embedded string.
4. The script does not set a permanent password.
5. The subscriber sends the ID and the one-time password shown in RustDesk.
6. The agent enters those values and starts the session.

The setup page is `/rustdesk/setup/:token`. The token is signed for the account. The page offers:

- `windows.ps1` — PowerShell, elevates to Administrator
- `linux.sh` — Debian/Ubuntu `.deb` or RHEL-family `.rpm`, run as root
- `macos.sh` — disk image install, asks for `sudo`

Each script follows the official client-deployment format: `rustdesk_cfg` holds the config string, then the script installs RustDesk and runs `--config`. Chatwoot builds that string from Settings → Remote access as reversed URL-safe Base64 of `{"host","relay","api","key"}`. See [RustDesk client deployment](https://rustdesk.com/docs/en/self-host/client-deployment/) and [client configuration](https://rustdesk.com/docs/en/self-host/client-configuration/).

The agent machine also needs a client pointed at the same server. The administrator can open the same setup link from Settings → Remote access.

## Start a session

1. The subscriber client is already using this server.
2. The agent opens Remote access and asks the subscriber for the ID and the one-time password shown on the subscriber screen.
3. The agent enters those values and clicks Connect.
4. Chatwoot opens RustDesk on the agent computer with a `rustdesk://` connection URL for that ID, this ID server, and the one-time password.
5. The subscriber receives a message asking them to keep RustDesk open and accept the connection. The message does not repeat the subscriber ID.
6. The password is written in a private note for the agent. The session expires after the configured minutes.

The agent computer needs RustDesk installed and pointed at the same server. The administrator can open the setup link from Settings → Remote access.

## What this does not do

- It does not call a RustDesk API to mint a session. That API does not exist on `hbbs`/`hbbr`.
- It does not ship a branded or preconfigured RustDesk build. Custom client generation is a Pro feature.
- It does not put the session password in the subscriber message or in the setup script.
- It does not embed a remote desktop viewer inside Chatwoot. The agent connects from the RustDesk client on the agent computer.
