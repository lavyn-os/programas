#!/bin/bash
# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Junta os pacotes .deb no repositório apt (a pasta do repositório lavyn-os/apt) e assina com a chave do Lavyn.
# Uso: GNUPGHOME=<pasta da chave> ./publicar-apt.sh <pasta dos .deb> <pasta do repositório apt>
set -e
DEBS="${1:?pasta dos .deb}"; REPO="${2:?pasta do repositório}"; SUITE=estavel
mkdir -p "$REPO/pool/main" "$REPO/dists/$SUITE/main/binary-amd64"
cp -n "$DEBS"/*.deb "$REPO/pool/main/" 2>/dev/null || true
cd "$REPO"
apt-ftparchive --arch amd64 packages pool/main > "dists/$SUITE/main/binary-amd64/Packages"
gzip -9nkf "dists/$SUITE/main/binary-amd64/Packages"
apt-ftparchive \
  -o APT::FTPArchive::Release::Origin="Lavyn OS" -o APT::FTPArchive::Release::Label="Lavyn OS" \
  -o APT::FTPArchive::Release::Suite="$SUITE" -o APT::FTPArchive::Release::Codename="$SUITE" \
  -o APT::FTPArchive::Release::Architectures="amd64 all" -o APT::FTPArchive::Release::Components="main" \
  -o APT::FTPArchive::Release::Description="Programas do Lavyn OS" \
  release "dists/$SUITE" > "dists/$SUITE/Release.tmp"
mv "dists/$SUITE/Release.tmp" "dists/$SUITE/Release"
FP=$(gpg --list-secret-keys --with-colons | awk -F: '/^fpr/{print $10; exit}')
gpg --batch --yes -u "$FP" --clearsign -o "dists/$SUITE/InRelease" "dists/$SUITE/Release"
gpg --batch --yes -u "$FP" -abs -o "dists/$SUITE/Release.gpg" "dists/$SUITE/Release"
gpg --export "$FP" > lavyn-os.gpg
echo "publicado: $(ls pool/main | wc -l) pacotes"
