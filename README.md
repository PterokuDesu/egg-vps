<p align="center">
  <img src="https://cdn.zass.in/eG0H4qm8wU.png" alt="Maskot PterokuDesu" width="180">
</p>

<h1 align="center">VPS Container (SSH, Linux)</h1>

<p align="center">
  Egg Pterodactyl dan Pelican untuk sistem Linux lengkap yang diakses lewat SSH sebagai root.<br>
  Pilih distro, nyalakan server, login.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Debian-13-A81D33?style=for-the-badge&logo=debian&logoColor=white" alt="Debian">
  <img src="https://img.shields.io/badge/Ubuntu-26.04-E95420?style=for-the-badge&logo=ubuntu&logoColor=white" alt="Ubuntu">
  <img src="https://img.shields.io/badge/Alpine-3.23-0D597F?style=for-the-badge&logo=alpinelinux&logoColor=white" alt="Alpine">
  <img src="https://img.shields.io/badge/AlmaLinux-10-000000?style=for-the-badge&logo=almalinux&logoColor=white" alt="AlmaLinux">
  <img src="https://img.shields.io/badge/Rocky-10-10B981?style=for-the-badge&logo=rockylinux&logoColor=white" alt="Rocky Linux">
  <img src="https://img.shields.io/badge/Fedora-44-51A2DA?style=for-the-badge&logo=fedora&logoColor=white" alt="Fedora">
  <img src="https://img.shields.io/badge/Arch-rolling-1793D1?style=for-the-badge&logo=archlinux&logoColor=white" alt="Arch Linux">
  <img src="https://img.shields.io/badge/Kali-rolling-557C94?style=for-the-badge&logo=kalilinux&logoColor=white" alt="Kali Linux">
  <img src="https://img.shields.io/badge/openSUSE-Tumbleweed-73BA25?style=for-the-badge&logo=opensuse&logoColor=white" alt="openSUSE">
</p>

<p align="center">
  <a href="https://www.pterokudesu.com/help">Pusat bantuan</a>
  &nbsp;/&nbsp;
  <a href="https://www.pterokudesu.com">Beli panel</a>
</p>

---

Dibuat dan dipakai di [PterokuDesu](https://www.pterokudesu.com). Sistem Linux penuh (`apt`, `apk`, `dnf`, `pacman`, atau `zypper`) berjalan di dalam server panel, dan kamu masuk lewat SSH sebagai `root`.

## Distro

| Distro | Pilihan |
|---|---|
| Debian | `debian-13`, `debian-12` |
| Ubuntu | `ubuntu-24.04`, `ubuntu-26.04`, `ubuntu-22.04` |
| Alpine | `alpine-3.23`, `alpine-3.22` |
| AlmaLinux | `almalinux-10`, `almalinux-9` |
| Rocky Linux | `rocky-10`, `rocky-9` |
| Fedora | `fedora-44`, `fedora-43` |
| Arch Linux | `arch` |
| Kali Linux | `kali` |
| openSUSE | `opensuse-tumbleweed` |

Sistem diunduh dari server image resmi Linux Containers saat server pertama kali dinyalakan (sekitar 1 sampai 3 menit), diverifikasi checksum, lalu dipasang langsung di folder server. Setelah itu server menyala dalam hitungan detik.

## Cara pakai

1. Buat server dengan egg ini dan pilih **Sistem operasi**.
2. Nyalakan. Kartu akses SSH (alamat, port, username, password) tampil di Console.
3. Login dari mana saja:

```
ssh root@alamat-server -p port-server
```

Alamat dan port juga ada di tab **Network** server. Untuk login tanpa password, isi **Public key SSH** dengan public key kamu.

## Folder Server & SSH Satu Dunia

Isi folder server di Files dan SFTP adalah sistem Linux itu sendiri: `bin`, `etc`, `usr`, `home`, `root`, dan seterusnya. Apa pun yang kamu buat atau ubah di Files langsung terlihat di SSH, dan sebaliknya (misalnya `/root` di SSH adalah folder `root` di Files). Hati-hati saat menghapus folder sistem seperti `etc` atau `bin`; kalau sistem rusak, ketik `reinstall` di Console.

## Perintah Console

| Perintah | Fungsi |
|---|---|
| `help` | Daftar perintah |
| `info` | Tampilkan ulang kartu akses SSH |
| `status` | Info sistem, uptime, RAM, dan disk |
| `password` | Buat password root baru yang acak |
| `distros` | Daftar distro yang tersedia |
| `reinstall [distro]` | Hapus semua data dan pasang ulang (ada konfirmasi `[y/N]`, password ikut direset) |
| lainnya | Dijalankan sebagai root di dalam sistem Linux |

`reinstall debian-12` memasang ulang dengan distro lain tanpa mengubah variabel di panel dan tanpa perlu menekan Restart.

## Variabel

| Variabel | Default | Keterangan |
|---|---|---|
| `DISTRO` | `debian-13` | Sistem operasi, dipilih saat pertama kali |
| `PAKET_AWAL` | `dasar` | `minimal` tanpa paket tambahan, `dasar` nano, curl, wget, git, unzip, htop, `pengembang` dasar ditambah kompiler dan Python |
| `PAKET_TAMBAHAN` | kosong | Nama paket dipisah spasi, dipasang sekali bersama paket awal (contoh: `ffmpeg nodejs`) |
| `ROOT_PASSWORD` | kosong | Kosong berarti password acak. Mengubah nilainya mengganti password root |
| `SSH_PUBLIC_KEY` | kosong | Satu baris public key untuk login tanpa password |
| `ALLOW_FORWARDING` | `0` | `1` mengizinkan tunnel SSH (`ssh -L`, `ssh -R`) |

`PAKET_AWAL` dan `PAKET_TAMBAHAN` hanya berlaku saat pemasangan pertama dan setelah `reinstall`.

## Batasan

Ini sistem Linux yang berjalan sebagai container, bukan VPS dengan kernel sendiri.

- Tidak ada systemd, jadi `systemctl` tidak berfungsi. Jalankan layanan langsung atau lewat `screen` dan `tmux`.
- Tidak bisa menjalankan Docker, VPN kernel (WireGuard, OpenVPN TUN), atau mengubah pengaturan kernel.
- Akses root bersifat tiruan: cukup untuk memasang paket dan mengatur sistem, bukan untuk operasi tingkat kernel.
- Program yang banyak memanggil sistem (kompilasi besar, database berat) lebih lambat dibanding VPS biasa.
- Perintah seperti `free`, `top`, dan `uptime` menampilkan angka milik node, bukan jatah server. Batas RAM yang sebenarnya ada di perintah `status` Console dan di panel.
- Alpine 3.23 belum bisa memasang paket (`apk` versi 3 belum kompatibel). Pakai Alpine 3.22.
- Port yang bisa diakses dari luar hanya port yang dialokasikan ke server.

## Lisensi

[MIT](LICENSE), hak cipta PterokuDesu.
