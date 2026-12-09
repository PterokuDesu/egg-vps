#!/usr/bin/env bash
set -euo pipefail
IMG="${1:?pemakaian: tests/smoke.sh image:tag distro}"
DISTRO="${2:?distro, contoh debian-13}"
DIR="$(mktemp -d)"; chmod 777 "$DIR"
NAME="vps-smoke-$$"
PORT=22222
trap 'docker logs "$NAME" 2>&1 | tail -n 40 || true; docker rm -f "$NAME" >/dev/null 2>&1 || true; rm -rf "$DIR" 2>/dev/null || true' EXIT

fail() { echo "GAGAL: $*"; exit 1; }

case "$DISTRO" in
    debian-*) ID=debian; PKG='apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nano >/dev/null' ;;
    ubuntu-*) ID=ubuntu; PKG='apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nano >/dev/null' ;;
    kali)     ID=kali;   PKG='apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nano >/dev/null' ;;
    alpine-*) ID=alpine; PKG='apk add --no-cache nano >/dev/null' ;;
    almalinux-*) ID=almalinux; PKG='dnf install -y -q nano >/dev/null' ;;
    rocky-*)  ID=rocky;  PKG='dnf install -y -q nano >/dev/null' ;;
    fedora-*) ID=fedora; PKG='dnf install -y -q nano >/dev/null' ;;
    arch)     ID=arch;   PKG='pacman-key --init >/dev/null 2>&1; pacman-key --populate archlinux >/dev/null 2>&1; pacman -Sy --noconfirm nano >/dev/null' ;;
    opensuse-tumbleweed) ID=opensuse-tumbleweed; PKG='zypper -n -q in nano >/dev/null' ;;
    *) fail "distro tidak dikenal" ;;
esac

start() {
    docker rm -f "$NAME" >/dev/null 2>&1 || true
    docker run -d --name "$NAME" --user 1234:1234 --read-only --tmpfs /tmp:rw,exec,nosuid \
        --cap-drop ALL --security-opt no-new-privileges -v "$DIR":/home/container \
        -e STARTUP=vps-start -e SERVER_PORT=2222 -e DISTRO="$DISTRO" -e PAKET_AWAL="${PAKET_AWAL_TEST:-minimal}" "$@" \
        -p "$PORT":2222 "$IMG" >/dev/null
    for _ in $(seq 1 900); do
        docker logs "$NAME" 2>&1 | grep -q "SSH AKTIF" && { sleep 1; return 0; }
        [ "$(docker inspect -f '{{.State.Running}}' "$NAME")" = "true" ] || fail "container berhenti sebelum SSH siap"
        sleep 1
    done
    fail "SSH tidak siap dalam 15 menit"
}

SSH=(ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=20 -p "$PORT")

echo "== 1. pasang sistem dan login dengan password acak =="
start
get_pw() { docker logs "$NAME" 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | sed -n 's/^Password : //p' | head -n1; }
PW="$(get_pw)"
[ -n "$PW" ] || fail "password awal tidak tampil di Console"
out="$(sshpass -p "$PW" "${SSH[@]}" root@127.0.0.1 '. /etc/os-release; id -u; echo $ID; echo $((6*7))')"
echo "$out"
[ "$(echo "$out" | sed -n 1p)" = "0" ] || fail "bukan root"
[ "$(echo "$out" | sed -n 2p)" = "$ID" ] || fail "sistem bukan $ID"
[ "$(echo "$out" | sed -n 3p)" = "42" ] || fail "perintah tidak dieksekusi"

echo "== 2. paket bisa dipasang =="
PKGV="$(printf '%s' "$PKG" | sed 's#>/dev/null##g')"
if ! sshpass -p "$PW" "${SSH[@]}" root@127.0.0.1 "( $PKGV ) > /root/pkg.log 2>&1 && nano --version | head -n1"; then
    echo "--- LOG PEMASANGAN PAKET (percobaan pertama) ---"
    sshpass -p "$PW" "${SSH[@]}" root@127.0.0.1 'tail -n 45 /root/pkg.log' || true
    fail "pemasangan paket gagal"
fi

echo "== 3. password salah ditolak =="
if sshpass -p "salah-sekali" "${SSH[@]}" -o NumberOfPasswordPrompts=1 root@127.0.0.1 true 2>/dev/null; then fail "password salah diterima"; fi

echo "== 4. data bertahan, password dan key dari variabel =="
sshpass -p "$PW" "${SSH[@]}" root@127.0.0.1 'echo tetap > /root/penanda'
docker kill --signal=SIGINT "$NAME" >/dev/null
for _ in $(seq 1 15); do
    [ "$(docker inspect -f '{{.State.Running}}' "$NAME")" = "false" ] && break
    sleep 1
done
[ "$(docker inspect -f '{{.State.Running}}' "$NAME")" = "false" ] || fail "container tidak berhenti setelah SIGINT"
ssh-keygen -q -t ed25519 -N '' -f "$DIR/../vps-key" <<<y >/dev/null
start -e ROOT_PASSWORD='Password-Baru-456' -e SSH_PUBLIC_KEY="$(cat "$DIR/../vps-key.pub")"
[ "$(sshpass -p 'Password-Baru-456' "${SSH[@]}" root@127.0.0.1 'cat /root/penanda')" = "tetap" ] || fail "data hilang setelah restart"
[ "$("${SSH[@]}" -i "$DIR/../vps-key" -o PasswordAuthentication=no root@127.0.0.1 'echo key-ok')" = "key-ok" ] || fail "login dengan key gagal"

echo "== 5. forwarding dimatikan secara default =="
"${SSH[@]}" -i "$DIR/../vps-key" -f -N -o ExitOnForwardFailure=yes -L 28080:127.0.0.1:2222 root@127.0.0.1
sleep 1
banner="$(timeout 8 bash -c 'exec 3<>/dev/tcp/127.0.0.1/28080; head -c 4 <&3' 2>/dev/null || true)"
pkill -f "28080:127.0.0.1:2222" || true
[ "$banner" != "SSH-" ] || fail "forwarding seharusnya ditolak"

if [[ "$DISTRO" =~ ^(debian-13|alpine-3.22|rocky-9)$ ]]; then
    echo "== 6. paket awal (dasar) terpasang otomatis =="
    docker rm -f "$NAME" >/dev/null 2>&1 || true
    DIR="$(mktemp -d)"; chmod 777 "$DIR"
    PAKET_AWAL_TEST=dasar start
    PW="$(get_pw)"; [ -n "$PW" ] || fail "password awal tidak tampil (uji paket awal)"
    sshpass -p "$PW" "${SSH[@]}" root@127.0.0.1 'command -v nano && command -v git && command -v wget && command -v curl' || fail "paket awal tidak terpasang"
fi

echo "SEMUA UJI LULUS"
