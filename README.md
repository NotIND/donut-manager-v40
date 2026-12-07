# Donut Manager 4.0 — Bedrock mobile menus and hopper mapping

A single HTTPS dashboard for Java and Bedrock Minecraft accounts on servers that explicitly authorize automated clients and VPN connections. Five isolated VPN workers, five saved profiles per slot (25 total assigned profiles). Accounts and VPN Configuration are separate dashboard views. Domain names and public IPv4 endpoints are supported. No bot starts without its selected VPN and a matching tunnel route. The tested-on-user-VPS namespace permission correction is bundled in fresh installations.

## One-line VPS installation

On a fresh Ubuntu/Debian VPS with systemd, a public IPv4 and a sudo-enabled non-root SSH account, run the following line. Git is installed if missing. On AWS, the installer tries IMDSv2 for the public address; on other hosts it asks for the public IPv4. If metadata fails or returns the wrong address, set `PUBLIC_IP` explicitly. The installer requires a dedicated VPS because it enables IPv4 forwarding, and does not open cloud firewall ports automatically. Review the source before executing.

```bash
sudo apt-get update && sudo apt-get install -y git && git clone https://github.com/NotIND/donut-manager-v40.git "$HOME/donut-manager" && bash "$HOME/donut-manager/scripts/install-vps.sh"
```

The repository URL assumes you upload this ZIP to `NotIND/donut-manager-v40`. If you use another owner or repository name, replace the URL in the command and in this README. Do not install over an existing instance; see the purge instructions below. To set an explicit address, run `PUBLIC_IP=YOUR_VPS_IPV4 bash ~/donut-manager/scripts/install-vps.sh` after cloning. Optionally set `PORT=3001` (default 3000). Allow inbound TCP on the selected port **only from your trusted administrator IP** in the cloud firewall. Never publish `.ovpn`, auth credentials, `data/`, or runtime files in GitHub.

The script installs dependencies, a local Node 24 runtime, OpenVPN management, and enables `donut-manager.service` and `donut-vpn-admin.socket`. It checks the local HTTPS listener and prints the dashboard address. No Minecraft server address or VPN credentials are required during installation. The dashboard restarts automatically on failure and starts after reboot while the VPS is running; this does not guarantee uninterrupted availability. Enabled VPN workers also start after reboot. Only recorded, eligible transient failures are resumed after an unexpected worker exit; a deliberate stop, clean restart, unknown failure or access rejection does not trigger automatic login. Start bots manually after a deliberate restart.

## Open the dashboard

Use the printed `https://VPS_PUBLIC_IP:3000` URL. The initial username is `admin`. Retrieve the generated password through SSH:

```bash
cat ~/donut-manager/data/dashboard-password
openssl x509 -in ~/donut-manager/data/tls-cert.pem -noout -fingerprint -sha256
```

Verify the self-signed TLS certificate fingerprint via SSH before supplying credentials. Do not send passwords or keys to anyone. Restrict dashboard access at the firewall.

## Configuration

- **Accounts**: Open Server settings, enter a public domain or IPv4, explicit Java and Bedrock versions and ports, and confirm that both endpoints authorize automated clients and VPN use. Save. DNS A records are pinned at save; disconnect every slot, resave and reconnect if the addresses change. SRV and IPv6 are not supported.
- **VPN configuration**: Select Manage for a slot, upload a trusted `.ovpn` profile with numeric IPv4 VPN remotes and inline CA, enter its authorized OpenVPN credentials, save, connect and refresh status. The root management service validates profiles; credentials are stored root-only. No SCP or manual terminal configuration is needed.
- **Accounts**: Add profiles in the selected Java or Bedrock tab. Select and save the route-ready VPN slot before starting. A full slot cannot accept more profiles. Verify the exit addresses and the server's observed login addresses before adding more clients. Use only within the actual server staff permission.

```bash
cd ~/donut-manager
sudo bash scripts/verify-vpn-egress.sh
sudo systemctl is-active donut-manager donut-vpn-admin.socket
sudo systemctl is-active dmvpn-worker@1
sudo journalctl -u dmvpn-worker@1 -n 40 --no-pager
```

Capacity is per slot, not per measured public IP. Distinct public IP verification is manual; multiple VPN profiles can share an exit IP. Check again after reconnects. Bedrock uses native RakNet on Ubuntu/Debian VPS installs, matching the transport fix the user reported working. The installer installs build-essential, cmake and python3, rebuilds native RakNet if required, checks the native module and encodes test packets for each supported version before enabling the dashboard. The JavaScript transport remains an explicit option for non-VPS development; no silent backend fallback is used. The chat serialization fix is retained.

## Upgrade a working 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8 or 3.9 VPS (recommended)

Run as your usual SSH user after uploading this source archive to GitHub:

```bash
cd ~ && git clone https://github.com/NotIND/donut-manager-v40.git donut-manager-v40 && bash ~/donut-manager-v40/scripts/upgrade-vps.sh
```

This requires a working 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8 or 3.9 deployment. It verifies native RakNet, backs up source and stops/restarts the dashboard and previously active workers. It does not replace saved account data, authentication caches, root VPN profiles, server approval or firewall settings. Bots need to be started manually after the upgrade. The source backup path is printed. For a fresh deployment use the one-line installer above. The upgrade script is syntax-checked but has not been executed against a real systemd host in the build environment.

## Overnight reliability fixes (3.5)

The December 7 logs showed Java `ECONNRESET` and a Bedrock encrypted-packet checksum mismatch followed by a worker exit. Version 3.5 classifies known transient nested transport failures, including `EAI_AGAIN`, even during a retry before spawn. It uses controlled backoff and honors the existing per-profile retry limit and global auto-reconnect setting. A checksum failure after successful Bedrock spawn closes that session and permits a fresh connection, without modifying the library's encryption or accepting invalid packets. Late error events from retired clients with no remaining error listener no longer throw into the worker. Explicit kicks (including those arriving during a Java retry wait), authorization errors and TLS verification failures are terminal.

Workers keep a private atomic journal **only for known eligible transient retries**, scoped to the same account, slot and endpoint. An unexpected exit can resume a recorded retry with its budget intact; manual Stop, clean service shutdown, terminal errors, successful spawn, changed endpoints and disabled reconnect clear or invalidate that record. Unknown crashes and other previously healthy accounts are not automatically restarted. No VPN profiles, provider rules, routes, firewall policies or packet integrity checks were changed. The release does not guarantee that an upstream native crash cannot recur. No live overnight test was performed.

## Auto recovery command

Configure a slash command (for example `/home afk`) in each account's Auto recovery & reconnect settings. The command is scheduled once at a randomly selected whole-second delay of **23–30 seconds** after successful spawn, including after reconnect. Existing saved fixed delays are ignored. Blank commands remain disabled. Pending commands are cancelled when the bot stops or disconnects. The first transient retry uses the existing 2–6 second delay; repeated classified transport failures back off to at most 60 seconds. The dashboard reports local submission, not server confirmation. Timer execution can be delayed by host load.

## VPN connectivity troubleshooting

An active OpenVPN service does not prove usable internet connectivity. Check public exit IPs with `sudo bash scripts/verify-vpn-egress.sh`. An unauthenticated HTTPS request to `https://api.minecraftservices.com/minecraft/profile` should return HTTP 401 when reachable. If a tunnel cannot resolve names or complete TLS, investigate the existing provider connection. Do not change routes to evade a server restriction. Do not remove the firewall or disable certificate checks. The temporary DNS and MTU changes tried on the original VPS were not confirmed fixes and are intentionally not baked into this release. Provider profiles and credentials are not bundled.

### Worker-specific authentication check

The most recent successful recovery on the user's existing 3.3 installation involved an HTTPS check, restarting only the affected VPN worker and signing in again. It was not an additional code patch. This release packages a read-only probe of Microsoft/Xbox/Minecraft HTTPS endpoints from the actual worker's network and mount namespaces under its unprivileged service user. The app also reports recognized nested DNS/TLS/connect error codes without exposing tokens or raw cause messages.

```bash
cd ~/donut-manager
sudo bash scripts/check-vpn-worker.sh 5
```

Replace `5` with the affected account's slot. HTTP 200, 401, 403 and other valid HTTP responses establish reachability only, not successful authentication. If the worker probes pass but a client has failed after a temporary connection interruption, stop accounts using that worker and restart just that slot, for example:

```bash
sudo systemctl restart dmvpn-worker@5
sudo systemctl is-active dmvpn-worker@5
sudo bash scripts/check-vpn-worker.sh 5
```

Then use Account sign-in in the dashboard again and test one authorized account. Restarting a worker stops its running bots. If the probe fails, investigate the provider connection; don't disable TLS checks, firewall rules or change the other workers. If a server returns an explicit access rejection, stop and contact its staff. The probe is not a fix for server-side restrictions or a guarantee of UDP connectivity.

Use the VPN provider's authorized concurrent sessions and the server's actual permission; no assumption is made that a connected tunnel supplies a unique exit IP.

## Purge an old installation (destructive)

The following command clones the cleanup script into a temporary directory outside the old project. Review the list it prints, then type `DELETE DONUT` only if you want to permanently erase local Donut Manager accounts, sign-in caches, dashboard password, VPN profiles and named backups. The separate host `proton-always` VPN service, shared packages, SSH keys, live IPv4 forwarding, system logs and unrelated firewall settings are not removed. Custom paths and unrelated old services require manual inspection. Remote GitHub repos and phone downloads are not affected.

```bash
cd ~ && TMP=$(mktemp -d) && git clone https://github.com/NotIND/donut-manager-v40.git "$TMP/source" && bash "$TMP/source/scripts/uninstall-vps.sh" --purge && rm -rf -- "$TMP"
```

After purge, use the fresh installation one-liner above. Re-upload VPN configurations and sign in to Minecraft again.

## Testing / limitations

See `TESTING.md`. The installer and full root-level network setup have not been executed on a live VPS in this build environment. Check a single authorized account first. The user reported successful Java and Bedrock operation on the existing VPS after the namespace and native RakNet fixes and replacement of failing VPN profiles. The user subsequently confirmed both Java and Bedrock connected simultaneously on the existing 3.3 VPS after restarting the affected worker and signing in again. 3.5 preserves those 3.4 features and adds targeted recovery for the overnight errors. This is not a live-tested clean deployment.

## Interactive game menus (3.8 Java, 3.9 Bedrock)

Use Chat and send `/settings`, `/tpa <username>`, `/tpahere <username>` or `/home` on a server that permits the client. Actual server menus open in the dashboard; manual clicks only. Menu receipt is also logged in the selected account's chat.

- Java: existing inventory menus, inline confirmation, notice and multi-action dialogs, static command actions, static custom callbacks and dynamic/custom actions **without input fields**. Callback identifier and typed NBT payload come only from the current server menu and remain private on the worker. The length-prefixed anonymous NBT wire format addresses the upstream schema issue (https://github.com/PrismarineJS/minecraft-data/issues/1222). Packet ID comes from the installed serializer; no guessed packet IDs. The upgrade runs an installed-codec check for Java 1.21.11 and stops/rolls back if it fails. Registry-only dialogs, input-dependent Java dialogs, and other unsupported actions remain unavailable.
- Bedrock: supports existing modal/simple/custom forms and inventory display, now accepts the protocol's enum `first` for a container window ID as well as numeric IDs. Receives forms via both named and generic packet events, with deduplication of identical decoded events. Inventory actions require received slot and stack information and a tracked empty cursor. See the 3.9 notes below. No invented menus or unverified inventory actions. If the server or its Java-to-Bedrock bridge does not send a form or container packet, the dashboard cannot display that menu.
- Existing session/slot isolation, server rejection handling, encryption integrity, reconnect policy and 23–30 second recovery timing are unchanged. No automatic menu clicks. Stale menu tokens are rejected. Every displayed button submits only its own server-provided action.

No live DonutSMP menu capture, real Java codec run, actual Bedrock decoder run, browser end-to-end test or overnight VPS test was available in the build environment. The host codec checks are not live game tests. See TESTING.md for verification scope.

## Bedrock-only changes in 3.9

The new session starts with the normal empty client cursor, and actual player UI window 124/`ui` slot zero updates override it. Chest windows map to the standard container slot category when the inventory-content packet has a generic descriptor. Stack IDs must come from received items. No automatic menu clicks or fabricated stack IDs. Server-initiated closes are acknowledged once; manual close waits for its matching server acknowledgement. If it never arrives, manually stop and start only the Bedrock account on a permitted server. Unknown post-click cursor state remains blocked until a server update. Server-rejected item requests are not automatically replayed. No Java logic, VPN or encryption changes.

Actual live Bedrock menu clicks, server acknowledgements and installed packet serializers were not exercised here. The new tests use synthetic packet events. Existing Java callback checks remain on the VPS. If the server does not send a compatible menu or sufficient state, it cannot be controlled by this client.

## Bedrock 4.0 menu compatibility

On phones the Bedrock container panel uses a two-column list of occupied slots, retaining their original server slot numbers and hiding only empty cells. No horizontal swipe is necessary. Desktop retains the slot grid. Five-slot hopper windows now use the standard block-container stack request category when the server sends the generic descriptor. The user's five-slot Home submenu is consistent with a hopper; its actual window type has not been captured. Unknown types, dynamic IDs and missing stack or cursor state still block clicks. Unsupported mappings are logged with the window type, descriptor and slot count. Server acceptance remains necessary.

No Java engine or VPN changes. Existing saved data is preserved by the upgrade. No automated menu actions. See TESTING.md for scope.
