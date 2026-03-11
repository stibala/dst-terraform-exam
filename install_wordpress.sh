#!/bin/bash
# install_wordpress.sh
# This script installs WordPress, Apache, and PHP on an Amazon Linux 2 or Ubuntu instance.
# It also handles the EBS volume mounting.

set -e # Exit on error

# Wait for a 10GB block device to be attached
DEVICE=""
while [ -z "$DEVICE" ]; do
  echo "Waiting for 10GB volume to be attached..."
  # Look for a disk of size 10G (EBS volume)
  DEVICE=$(lsblk -dn -o NAME,SIZE | grep "10G" | awk '{print "/dev/"$1}')
  if [ -z "$DEVICE" ]; then
    sleep 5
  fi
done

echo "Found 10GB device at $DEVICE"

# Format the volume if it's new
if [ -z "$(blkid -o value -s TYPE "$DEVICE" 2>/dev/null)" ]; then
  echo "Formatting $DEVICE..."
  # Use ext4 for better compatibility across different OS
  mkfs -t ext4 "$DEVICE"
fi

# Create mount point and mount the volume
mkdir -p /var/www/html
mount "$DEVICE" /var/www/html

# Ensure the mount persists across reboots
grep -q "^$DEVICE /var/www/html " /etc/fstab || echo "$DEVICE /var/www/html ext4 defaults,nofail 0 2" >> /etc/fstab

# Detect OS and install dependencies
. /etc/os-release
if [ "$ID" = "ubuntu" ] || [ "$ID_LIKE" = "debian" ]; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -y
  apt-get install -y apache2 php libapache2-mod-php php-mysql mariadb-client wget tar
  systemctl start apache2
  systemctl enable apache2
  WEB_USER="www-data"
  WEB_GROUP="www-data"
elif [ "$ID" = "amzn" ] || echo "$ID_LIKE" | grep -Eq "fedora|rhel|centos"; then
  if command -v dnf >/dev/null 2>&1; then
    dnf -y update
    dnf -y install httpd php php-mysqlnd mariadb105 wget tar
  else
    yum -y update
    if command -v amazon-linux-extras >/dev/null 2>&1; then
      amazon-linux-extras enable php8.2 || true
      yum clean metadata
    fi
    yum -y install httpd php php-mysqlnd mariadb wget tar
  fi
  systemctl start httpd
  systemctl enable httpd
  WEB_USER="apache"
  WEB_GROUP="apache"
else
  echo "Unsupported OS: $ID"
  cat /etc/os-release || true
  exit 1
fi

# Download WordPress
cd /tmp
wget https://wordpress.org/latest.tar.gz
tar -xzf latest.tar.gz
cp -rn wordpress/* /var/www/html/
rm -rf wordpress latest.tar.gz

# Create wp-config.php
cd /var/www/html
cp wp-config-sample.php wp-config.php

# Safely write variables to wp-config.php
DB_NAME_B64=$(echo -n "${db_name}" | base64)
DB_USER_B64=$(echo -n "${db_username}" | base64)
DB_PASS_B64=$(echo -n "${db_password}" | base64)
DB_HOST_B64=$(echo -n "${db_endpoint}" | base64)

cat <<EOF_PHP > wp-setup-config.php
<?php
\$db_name = base64_decode("$DB_NAME_B64");
\$db_user = base64_decode("$DB_USER_B64");
\$db_pass = addslashes(base64_decode("$DB_PASS_B64"));
\$db_host = base64_decode("$DB_HOST_B64");

\$config = file_get_contents('wp-config.php');

\$config = str_replace('database_name_here', \$db_name, \$config);
\$config = str_replace('username_here', \$db_user, \$config);
\$config = str_replace('password_here', \$db_pass, \$config);
\$config = str_replace('localhost', \$db_host, \$config);

file_put_contents('wp-config.php', \$config);
?>
EOF_PHP

# Run the helper script
php wp-setup-config.php
rm wp-setup-config.php

# Set permissions
chown -R $WEB_USER:$WEB_GROUP /var/www/html
chmod -R 755 /var/www/html

echo "WordPress installation complete."
