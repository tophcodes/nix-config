# shellcheck shell=bash
# Lend YubiKeys plugged into this Mac to another host over USB/IP.
#
# Asks which of the connected keys to lend, starts the USB/IP server for
# exactly those (needs sudo here), opens an SSH session to the host with a
# reverse tunnel for port 3240 and attaches every exported key there (needs
# sudo there). Ctrl-C or leaving the session detaches the keys and stops the
# server, after which macOS owns them again. While a key is lent, this Mac
# cannot use it.
#
# The server tells keys apart by the serial number in their USB descriptor,
# which a YubiKey only reports after `ykman otp settings --serial-usb-visible`.
# Firmware 5.1 ignores that flag; one such key per Mac stays selectable as
# "the key without a serial".
#
# Usage: yk-relay [host]   (default: endurance)
set -euo pipefail

SERVER="${YK_RELAY_SERVER:-$HOME/code/usbip/target/release/examples/host}"
# Product ID of a YubiKey 5 with OTP, FIDO and CCID enabled.
YUBIKEY="1050:0407"
HOST="${1:-endurance}"
PORT=3240

# One line per connected key: serial, model, and the names of its age
# identities. ykman and age-plugin-yubikey both read without a PIN.
list_keys() {
  local identities
  identities=$(age-plugin-yubikey --list-all 2>/dev/null |
    sed -n 's/^#  *Serial: \([0-9]*\), Slot: .*/\1/p; s/^#  *Name: \(.*\)/\1/p' |
    paste - - || true)
  ykman list | while read -r line; do
    serial=${line##*Serial: }
    model=${line% Serial: *}
    names=$(printf '%s\n' "$identities" | awk -F '\t' -v s="$serial" '$1 == s { print $2 }' | paste -sd ',' - | sed 's/,/, /g')
    printf '%s\t%s\t%s\n' "$serial" "$model" "$names"
  done
}

# Runs on the host under bash; its login shell may be fish. Attaches every
# YubiKey the tunnel exports and detaches exactly the ports it took.
read -r -d '' REMOTE <<'EOF' || true
set -euo pipefail
expected=$1
sudo -v
# usbip port reads the vhci status without root; under sudo it printed no ports.
ports() { usbip port 2>/dev/null | sed -n 's/^Port \([0-9]*\):.*/\1/p' | sort; }
before=$(ports)
attached=""
detach() {
  for port in $attached; do sudo usbip detach -p "$port" >/dev/null || true; done
  echo "yk-relay: detached ${attached:-nothing} from $(hostname)"
}
trap detach EXIT
trap 'exit 0' INT TERM HUP
busids=$(sudo usbip list -r localhost | sed -n 's/^ *\([0-9-]*\): Yubico.*/\1/p')
count=$(printf '%s' "$busids" | grep -c . || true)
if [ "$count" -eq 0 ]; then
  echo "yk-relay: no YubiKey exported on localhost:3240" >&2
  exit 1
fi
for busid in $busids; do sudo usbip attach -r localhost -b "$busid"; done
attached=$(comm -13 <(printf '%s\n' "$before") <(ports) | tr '\n' ' ')
if [ "$count" -ne "$expected" ]; then
  echo "yk-relay: $count of $expected keys exported; a key without --serial-usb-visible matches no filter" >&2
fi
echo "yk-relay: $count YubiKey(s) attached to $(hostname) on port(s) $attached. Ctrl-C releases them."
while sleep 3600; do :; done
EOF

if nc -z localhost "$PORT" 2>/dev/null; then
  echo "yk-relay: localhost:$PORT is already taken, another relay running?" >&2
  exit 1
fi

keys=$(list_keys)
if [ -z "$keys" ]; then
  echo "yk-relay: no YubiKey connected" >&2
  exit 1
fi
selected=$(printf '%s\n' "$keys" |
  fzf --multi --select-1 --delimiter '\t' \
    --header "Keys to lend to $HOST (Tab selects several)" |
  cut -f1)
if [ -z "$selected" ]; then
  echo "yk-relay: nothing selected" >&2
  exit 1
fi

# The USB descriptor carries the serial zero-padded to ten digits.
visible=$(ioreg -p IOUSB -l -w0 | sed -n 's/.*"USB Serial Number" = "\([0-9]\{10\}\)".*/\1/p')
hidden=0
for serial in $(printf '%s\n' "$keys" | cut -f1); do
  grep -qx "$(printf '%010d' "$serial")" <<<"$visible" || hidden=$((hidden + 1))
done
filters=()
for serial in $selected; do
  padded=$(printf '%010d' "$serial")
  if grep -qx "$padded" <<<"$visible"; then
    filters+=("$YUBIKEY:$padded")
  elif [ "$hidden" -eq 1 ]; then
    filters+=("$YUBIKEY:-")
  else
    echo "yk-relay: key $serial reports no USB serial, and neither do $((hidden - 1)) other connected keys; run 'ykman --device $serial otp settings --serial-usb-visible 1' and replug it" >&2
    exit 1
  fi
done

sudo -v
sudo "$SERVER" "${filters[@]}" &
server=$!
stop_server() {
  sudo pkill -INT -f "^$SERVER " 2>/dev/null || true
  wait "$server" 2>/dev/null || true
  echo "yk-relay: server stopped, the Mac owns the YubiKeys again"
}
trap stop_server EXIT

for _ in $(seq 50); do
  nc -z localhost "$PORT" 2>/dev/null && break
  sleep 0.1
done
nc -z localhost "$PORT" 2>/dev/null || {
  echo "yk-relay: server did not come up" >&2
  exit 1
}

encoded=$(printf '%s' "$REMOTE" | base64 | tr -d '\n')
# The SSH session ending, by Ctrl-C or otherwise, ends the relay.
ssh -t -o ExitOnForwardFailure=yes -R "$PORT:localhost:$PORT" "$HOST" \
  "exec bash -c 'eval \"\$(echo $encoded | base64 -d)\"' yk-relay ${#filters[@]}" || true
