# Donut Manager 4.0 local Bedrock hotfix

Apply to an existing, normally installed 4.0 VPS using the accompanying self-contained shell script. No GitHub update, dependency change or account reset is required. The script accepts the reviewed release files and the specific earlier `readPacket` diagnostic patch; any unexpected local modification stops installation before files or services are changed. It stages the full JavaScript regression suite, verifies the installed Bedrock codecs/native RakNet, backs up the seven modified files, stops the dashboard and previously active workers, installs the source and starts the services again. If an installation or service check fails, it attempts to restore the backed-up source and restart services. Start the bots manually after a successful installation. The installer does not alter authentication, saved data, routes, VPN profiles, firewall policies or server approvals.

## Fix scope

- In 4.0 every unclassified client error was fatal. Upstream `readPacket` already drops a packet that its decoder cannot parse. For version 1.26.60, only verified NBT invalid-tag errors arising from decoding InventoryContent (49) or InventorySlot (50), after spawn, now permit two isolated failures per rolling 60 seconds. The client invalidates the inventory and cursor mirror and prevents old click submissions until authoritative updates arrive. A third failure stops the affected session. This does not repair the underlying packet schema and cannot display items that never decode.
- All other unknown, login-time, explicit disconnect, packet violation and authentication failures remain terminal; normal previously supported transient transport recovery remains unchanged.
- Errors report the account UUID, packet ID, version, byte count and tag numbers when available, without raw packets or credentials. Command/form serialization is checked before enqueue when the installed serializer is present.
- The central dashboard now binds worker snapshots to both account UUID and assigned slot, preventing a stale snapshot from the old worker overriding a reassigned profile. Simulated commands and forms across two real Unix RPC sockets passed. Server-side permission, route-specific network conditions and packet contents may still vary.

## Validation

Three independent runs: 124 Node tests passed, 0 failed, 0 skipped on each run (372 passing test executions). Python VPN broker checks and Chromium smoke checks also passed each time; browser cases include 360/390/800px menus and opening/submitting the second account's menu when two menus are present. JavaScript and Bash syntax checks passed. No live Minecraft account, remote VPS, actual native RakNet runtime or real server packet capture was available. npm registry DNS failed (`EAI_AGAIN`) in the test environment. The local installer runs the real installed-codec check before making changes. This is a targeted reliability and menu-state hotfix, not a verified permanent protocol decoder fix or guarantee of zero disconnects.

## Diagnostics after installation

```bash
sudo journalctl -u 'dmvpn-worker@*.service' --since '20 minutes ago' --no-pager -o cat | grep -E 'BEDROCK-PACKET|Bedrock diagnostic|VPN route lost|server kick|packet violation' | tail -60
```

The packet ID, configured version and exact error distinguish an inventory decoder failure from another transport, server or authentication issue. Do not post auth tokens, keys or full packet buffers.
