#!/bin/bash

set -e

id ftpuser &>/dev/null || useradd -m ftpuser

: "${FTP_PASSWORD:?FTP_PASSWORD is not set}"

printf 'ftpuser:%s\n' "${FTP_PASSWORD}" | chpasswd

mkdir -p /home/ftpuser/wordpress

cat > /etc/vsftpd.conf << EOF
listen=YES
anonymous_enable=NO
local_enable=YES
write_enable=YES
local_umask=022

chroot_local_user=YES
allow_writeable_chroot=YES

pasv_enable=NO
EOF

exec vsftpd /etc/vsftpd.conf
