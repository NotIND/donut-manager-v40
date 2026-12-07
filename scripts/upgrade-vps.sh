#!/usr/bin/env bash
# Upgrade a working 3.2–3.9 deployment without touching root-owned VPN settings or account data.
set -euo pipefail
umask 077
SOURCE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
DEST="$HOME/donut-manager"
[[ $(id -u) != 0 && $SOURCE != "$DEST" && -x $DEST/.runtime/node/bin/node ]] || { echo 'Run as your normal VPS user from a separate 4.0 clone.'; exit 1; }
[[ -f $DEST/package.json && -f $DEST/src/vpn-worker.js && -f $DEST/scripts/vpn/check-namespace.sh ]] || { echo 'A working 3.2–3.9 VPS installation is required.'; exit 1; }
cd "$DEST"
export PATH="$DEST/.runtime/node/bin:$PATH"
node - "$SOURCE/package.json" <<'JS'
const assert=require('node:assert/strict'),fs=require('node:fs');
const old=JSON.parse(fs.readFileSync('package.json')),next=JSON.parse(fs.readFileSync(process.argv[2]));
assert.ok(['3.2.0','3.3.0','3.4.0','3.5.0','3.6.0','3.7.0','3.8.0','3.9.0'].includes(old.version),'Use fresh install for other versions');
for(const k of ['dependencies','overrides','engines'])assert.deepEqual(old[k],next[k],k+' differs; use fresh installation');
JS
# Prepare the already-tested-on-host native module before stopping any running bots.
sudo apt-get install -y build-essential cmake python3
if ! node -e "require('./.runtime/bedrock/node_modules/raknet-native')"; then
 (cd .runtime/bedrock && npm rebuild raknet-native --foreground-scripts)
fi
node -e "require('./.runtime/bedrock/node_modules/raknet-native')"
sudo systemctl is-active --quiet donut-manager
slots=(); for i in {1..5}; do if systemctl is-active --quiet "dmvpn-worker@$i"; then slots+=("dmvpn-worker@$i.service"); fi; done
BACKUP=$(mktemp -d "$HOME/donut-v40-backup-XXXXXX")
cp -a src public scripts tests README.md package.json start.sh install.sh .gitignore "$BACKUP/"
[[ ! -f TESTING.md ]] || cp -a TESTING.md "$BACKUP/"
if [[ -f .runtime/deps.sha256 ]]; then cp -a .runtime/deps.sha256 "$BACKUP/deps.sha256"; fi
oldhash=$(sha256sum package.json | awk '{print $1}')
matched=0; if [[ -f .runtime/deps.sha256 && $(cat .runtime/deps.sha256) == "$oldhash" ]]; then matched=1; fi
rollback(){
 rc=$?; trap - ERR; set +e
 echo "Upgrade failed; restoring source from $BACKUP" >&2
 sudo systemctl stop donut-manager
 if ((${#slots[@]})); then sudo systemctl stop "${slots[@]}"; fi
 cp -a "$BACKUP/"{src,public,scripts,tests,README.md,package.json,start.sh,install.sh,.gitignore} "$DEST/"
 if [[ -f $BACKUP/TESTING.md ]]; then cp -a "$BACKUP/TESTING.md" "$DEST/"; fi
 if [[ -f $BACKUP/deps.sha256 ]]; then cp -a "$BACKUP/deps.sha256" .runtime/deps.sha256; else rm -f .runtime/deps.sha256; fi
 sudo systemctl start donut-manager
 if ((${#slots[@]})); then sudo systemctl start "${slots[@]}"; fi
 exit "$rc"
}
trap rollback ERR
sudo systemctl stop donut-manager
if ((${#slots[@]})); then sudo systemctl stop "${slots[@]}"; fi
cp -a "$SOURCE/"{src,public,scripts,tests,README.md,TESTING.md,INSTALL_4.0.txt,package.json,start.sh,install.sh,.gitignore} "$DEST/"
# Dependencies are unchanged and the installed manifest fingerprint matched.
if ((matched)); then sha256sum package.json | awk '{print $1}' > .runtime/deps.sha256; fi
node scripts/check-bedrock.js
node scripts/check-java-menu.js
node --check src/manager.js
node --test tests/reliability.test.js tests/game-menu.test.js tests/menu-extra.test.js tests/custom-click.test.js
sudo systemctl start donut-manager
if ((${#slots[@]})); then sudo systemctl start "${slots[@]}"; fi
sleep 6
sudo systemctl is-active donut-manager donut-vpn-admin.socket
if ((${#slots[@]})); then sudo systemctl is-active "${slots[@]}"; fi
trap - ERR
printf 'Upgrade complete. Source backup: %s\nSaved accounts and VPN configurations remain. Restart bots manually in the dashboard.\n' "$BACKUP"
