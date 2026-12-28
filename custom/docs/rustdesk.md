# RustDesk remote access

Chatwoot starts a support session from the conversation. The subscriber uses the native RustDesk client against a self-hosted `hbbs`/`hbbr` pair. The official RustDesk download does not know that server. Chatwoot generates an unattended setup script from the ID server host and public key stored for the account, then sends the subscriber a setup link.

Self-hosted RustDesk has no API that creates a one-time session. The agent asks the subscriber for the ID and the one-time password shown on the subscriber screen, then Chatwoot opens that connection. Settings → Remote access chooses whether the agent opens the RustDesk client on this computer or the RustDesk web client in a new tab. The subscriber is asked to keep RustDesk open and accept the connection.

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
| 21118/TCP | `hbbs` | WebSocket for the web client |
| 21119/TCP | `hbbr` | WebSocket relay for the web client |

Ports 21115, 21116, and 21117 are required for the installed clients. Ports 21118 and 21119 are required only when agents open the web client. Keep 21118 and 21119 reachable only from the reverse proxy. `hbbs` and `hbbr` trust `X-Real-IP` and `X-Forwarded-For` on those ports, so a public exposure lets a client spoof its address. Port 21114 is the Pro web console and is unused on the open-source server.

## Enable the web client with WSS

The browser cannot talk to `hbbs` and `hbbr` over plain TCP. Put HTTPS in front of the ID server host and proxy the WebSocket ports:

```nginx
location /ws/id {
    proxy_pass http://127.0.0.1:21118;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "Upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_read_timeout 120s;
}

location /ws/relay {
    proxy_pass http://127.0.0.1:21119;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "Upgrade";
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_read_timeout 120s;
}
```

Chatwoot opens the public web client at `https://rustdesk.com/web/`. That page is a different origin from the ID server, so the reverse proxy must allow CORS from `rustdesk.com`:

```nginx
if ($http_origin ~* (https?://(www\.)?rustdesk\.com)) {
    add_header Access-Control-Allow-Origin $http_origin always;
    add_header Access-Control-Allow-Methods "GET, POST, PUT, DELETE, PATCH, OPTIONS" always;
    add_header Access-Control-Allow-Headers "Origin, Content-Type, Accept, Authorization" always;
    add_header Access-Control-Allow-Credentials true always;
}

if ($request_method = OPTIONS) {
    add_header Access-Control-Allow-Origin $http_origin always;
    add_header Access-Control-Allow-Methods "GET, POST, PUT, DELETE, PATCH, OPTIONS" always;
    add_header Access-Control-Allow-Headers "Origin, Content-Type, Accept, Authorization" always;
    add_header Access-Control-Allow-Credentials true always;
    add_header Content-Length 0;
    add_header Content-Type text/plain;
    return 204;
}
```

Use the ID server host name, not a bare IP address. The web client is only the agent side. The subscriber still needs the installed RustDesk client. See [RustDesk WSS and CORS](https://rustdesk.com/docs/en/self-host/rustdesk-server-pro/faq/).

Read the public key after the first start:

```sh
cat data/id_ed25519.pub
```

Keep `data/id_ed25519` private. Clients need only the `.pub` value.

Point DNS `rustdesk.example.com` at this host. Relay traffic uses the same host on port 21117 unless a separate relay name is configured on the client. The generated scripts set both the ID server and the relay to the host saved in Chatwoot.

## Save the server in Chatwoot

1. Sign in as an administrator.
2. Open Settings → Remote access.
3. Save the ID server host, the public key, the session expiry, and whether agents open the local client or the web client.
4. Turn on Enable remote access. The setting stays off until an administrator enables it, including on accounts that already saved a server.
5. Confirm `FRONTEND_URL` is the public Chatwoot URL. The setup link is built from that value.

Agents receive whether remote access is enabled and configured. The settings API returns the host, public key, and setup link to administrators. While remote access is off, the conversation button stays hidden.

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

If agents open the local client, the agent machine also needs RustDesk pointed at the same server. The administrator can open the same setup link from Settings → Remote access. The web client does not need that local install.

## Start a session

1. The subscriber client is already using this server.
2. After remote access is enabled, the agent opens Remote access and asks the subscriber for the ID and the one-time password shown on the subscriber screen.
3. The agent enters those values and clicks Connect.
4. Chatwoot opens the connection chosen in Settings → Remote access. The local client uses a `rustdesk://` URL. The web client opens `https://rustdesk.com/web/` in a new tab. Both URLs include the subscriber ID, this ID server, the public key, and the one-time password.
5. The subscriber receives a message asking them to keep RustDesk open and accept the connection. The message does not repeat the subscriber ID.
6. The password is written in a private note for the agent. The session expires after the configured minutes.

The local client needs RustDesk installed on the agent computer and pointed at the same server. The web client needs the WSS setup above.

## What this does not do

- It does not call a RustDesk API to mint a session. That API does not exist on `hbbs`/`hbbr`.
- It does not ship a branded or preconfigured RustDesk build. Custom client generation is a Pro feature.
- It does not put the session password in the subscriber message or in the setup script.
- It does not embed a remote desktop viewer inside Chatwoot. The agent connects from the local RustDesk client or from the web client in a new tab.
