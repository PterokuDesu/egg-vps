#!/usr/bin/env python3
"""Hasilkan egg-vps.json (format PTDL_v2)."""
import argparse
import datetime
import json
import pathlib

root = pathlib.Path(__file__).resolve().parent.parent
ap = argparse.ArgumentParser()
ap.add_argument("--owner", default="GANTI_USERNAME_GITHUB")
ap.add_argument("--author", default="GANTI@EMAIL-KAMU.com")
ap.add_argument("--image", default="egg-vps")
ap.add_argument("--tag", default="latest")
ap.add_argument("--out", default=str(root / "egg-vps.json"))
args = ap.parse_args()

img = f"ghcr.io/{args.owner.lower()}/{args.image}:{args.tag}"

distros = ["debian-13", "debian-12", "ubuntu-24.04", "ubuntu-26.04", "ubuntu-22.04",
           "alpine-3.23", "alpine-3.22", "almalinux-10", "almalinux-9", "rocky-10", "rocky-9",
           "fedora-44", "fedora-43", "arch", "kali", "opensuse-tumbleweed"]


def var(name, desc, env, default, rules):
    return {
        "name": name, "description": desc, "env_variable": env,
        "default_value": default, "user_viewable": True, "user_editable": True,
        "rules": rules, "field_type": "text",
    }


variables = [
    var("Sistem operasi",
        "Dipilih saat server pertama kali dinyalakan, lalu dipasang sekali. Pilihan: " + ", ".join(distros) + ". Mengganti nilai ini setelah terpasang tidak mengubah sistem; ketik 'reinstall <distro>' di Console untuk memasang ulang (menghapus semua data).",
        "DISTRO", "debian-13", "required|string|in:" + ",".join(distros)),
    var("Password root",
        "Kosongkan agar dibuatkan password acak yang ditampilkan di Console saat pertama kali. Isi (minimal 8 karakter) untuk menentukan sendiri; mengubah nilai ini akan mengganti password root.",
        "ROOT_PASSWORD", "", "nullable|string|min:8|max:64"),
    var("Public key SSH",
        "Opsional. Tempel satu baris public key (ssh-ed25519 AAAA...) untuk login tanpa password.",
        "SSH_PUBLIC_KEY", "", "nullable|string|max:2000"),
    var("Paket awal",
        "Dipasang sekali saat sistem pertama kali dipasang. minimal = tanpa paket tambahan, dasar = nano, curl, wget, git, unzip, htop, pengembang = dasar ditambah kompiler dan Python.",
        "PAKET_AWAL", "dasar", "required|string|in:minimal,dasar,pengembang"),
    var("Paket tambahan",
        "Opsional. Nama paket dipisah spasi (contoh: ffmpeg nodejs), dipasang sekali bersama paket awal lewat pengelola paket distro yang dipilih.",
        "PAKET_TAMBAHAN", "", "nullable|string|max:200"),
    var("Izinkan port forwarding SSH",
        "0 = tidak, 1 = ya. Tunnel SSH (ssh -L, ssh -R) dimatikan secara default.",
        "ALLOW_FORWARDING", "0", "required|boolean"),
]

egg = {
    "meta": {"version": "PTDL_v2", "update_url": None},
    "exported_at": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S+00:00"),
    "name": "VPS Container (SSH, Linux)",
    "author": args.author,
    "description": "Sistem Linux lengkap (Debian, Ubuntu, Alpine, AlmaLinux, Rocky, Fedora, Arch, Kali, openSUSE) yang bisa diakses lewat SSH sebagai root. Berjalan sebagai container: tanpa systemd, Docker, atau kernel sendiri.",
    "features": None,
    "docker_images": {"VPS Container": img},
    "file_denylist": [],
    "startup": "vps-start",
    "config": {
        "files": "{}",
        "startup": json.dumps({"done": "SSH AKTIF", "userInteraction": []}, indent=4),
        "logs": "{}",
        "stop": "^C",
    },
    "scripts": {
        "installation": {
            "script": (root / "egg" / "install.sh").read_text(),
            "container": "ghcr.io/pterodactyl/installers:alpine",
            "entrypoint": "ash",
        }
    },
    "variables": variables,
}

pathlib.Path(args.out).write_text(json.dumps(egg, indent=4, ensure_ascii=False) + "\n")
print("Ditulis:", args.out)
