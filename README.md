# VPS Ubuntu Installer

Toolkit kecil buat setup VPS Ubuntu baru dengan alur yang konsisten:

- install package dasar
- install Docker Engine
- install Docker Compose plugin
- install GitHub CLI (`gh`)
- login GitHub non-interaktif pakai token dari file `.env`
- kirim folder installer ini ke server lalu jalankan otomatis

Script di sini diasumsikan dijalankan di VPS Ubuntu yang masih fresh dan kamu login sebagai `root`, jadi tidak perlu pakai `sudo`.

## Struktur

- `scripts/setup-vps.sh`
  Script utama yang dijalankan di server.
- `scripts/push-and-run.sh`
  Helper dari laptop/local untuk upload folder ini ke server lalu menjalankan setup.
- `vps-setup.env.example`
  Template konfigurasi. Salin lalu isi nilai yang dibutuhkan.

## 1. Setup SSH seperti yang sudah kamu lakukan

Contoh:

```bash
ssh-keygen -t ed25519 -C "vps-saya"
```

Simpan misalnya ke:

```bash
/Users/jauharmaknun/.ssh/id_ed25519_vps_saya
```

Kirim public key:

```bash
cat ~/.ssh/id_ed25519_vps_saya.pub | ssh user@IP_SERVER "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys"
```

Isi `~/.ssh/config`:

```sshconfig
Host vps-saya
    HostName IP_SERVER
    User root
    IdentityFile ~/.ssh/id_ed25519_vps_saya
    IdentitiesOnly yes
```

Tes:

```bash
ssh vps-saya
```

## 2. Siapkan file env

Salin template:

```bash
cp vps-setup.env.example .env
```

Lalu edit `.env`:

```bash
nano .env
```

Contoh isi minimal:

```env
GH_USERNAME=foldadjo
GH_TOKEN=isi_token_github_kamu_di_sini
GIT_NAME=foldadjo
GIT_EMAIL=you@example.com
APP_DIR=/opt/apps
```

Catatan penting:

- Jangan commit `.env`.
- Jangan simpan token langsung di script.
- Kalau token GitHub yang sempat kamu kirim tadi adalah token asli, sebaiknya langsung rotate atau hapus dan buat token baru.

## 3. Upload dan jalankan installer dari laptop

Dari folder ini, jalankan:

```bash
bash scripts/push-and-run.sh saya
```

Kalau file env bukan `.env`, bisa kirim manual:

```bash
bash scripts/push-and-run.sh saya /path/ke/file.env
```

Script akan:

- konek lewat `ssh` dan `scp` pakai host alias dari `~/.ssh/config`
- membuat folder temporary acak di server
- upload seluruh isi folder installer ini
- copy file env ke server
- menjalankan `scripts/setup-vps.sh`
- menghapus ulang folder temporary itu setelah selesai

Karena kamu sudah pakai SSH key, alur ini tidak perlu password lagi selama host alias dan `IdentityFile` di `~/.ssh/config` sudah benar.

Kalau mau folder remote tidak dihapus untuk debugging:

```bash
KEEP_REMOTE=1 bash scripts/push-and-run.sh saya
```

## 4. Setelah selesai

Cek versi:

```bash
ssh saya
docker --version
docker compose version
gh --version
gh auth status
git --version
```

## Yang dilakukan script server

`scripts/setup-vps.sh` akan:

1. update apt
2. install package dasar seperti `curl`, `git`, `ca-certificates`, `gnupg`
3. tambah repository Docker resmi
4. install `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin`, `docker-compose-plugin`
5. tambah repository GitHub CLI resmi
6. install `gh`
7. login GitHub pakai `GH_TOKEN` bila tersedia
8. set global git config bila `GIT_NAME` dan `GIT_EMAIL` diisi
9. buat direktori aplikasi bila `APP_DIR` diisi

## Jalankan manual di server

Kalau tidak mau pakai helper upload, kamu bisa copy folder ini sendiri lalu di server jalankan:

```bash
cd /root/vps-installer
cp vps-setup.env.example .env
nano .env
bash scripts/setup-vps.sh .env
```

Atau tanpa file env:

```bash
bash scripts/setup-vps.sh
```

## Notes

- Script ini fokus ke Ubuntu baru.
- Script aman dijalankan ulang untuk sebagian besar langkah, tapi tetap idealnya dipakai di server fresh.
- Karena kamu login sebagai `root`, pengalaman pakai terminal sudah otomatis tanpa `sudo`.
