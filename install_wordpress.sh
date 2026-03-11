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
if [ -z "$(lsblk -f $DEVICE | grep -v FSTYPE | awk '{print $2}')" ]; then
  echo "Formatting $DEVICE..."
  # Use ext4 for better compatibility across different OS
  mkfs -t ext4 $DEVICE
fi

# Create mount point and mount the volume
mkdir -p /var/www/html
mount $DEVICE /var/www/html

# Ensure the mount persists across reboots
echo "$DEVICE /var/www/html ext4 defaults,nofail 0 2" >> /etc/fstab

# Detect OS and install dependencies
if [ -f /etc/debian_version ]; then
  # Ubuntu/Debian
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -y
  apt-get install -y apache2 php libapache2-mod-php php-mysql mariadb-client wget

  # Start Apache
  systemctl start apache2
  systemctl enable apache2

  WEB_USER="www-data"
  WEB_GROUP="www-data"
elif [ -f /etc/redhat-release ]; then
  # Amazon Linux 2 / RHEL
  yum update -y
  amazon-linux-extras install -y php8.1 mariadb10.5
  yum install -y httpd mariadb

  # Start Apache
  systemctl start httpd
  systemctl enable httpd

  WEB_USER="apache"
  WEB_GROUP="apache"
else
  echo "Unsupported OS"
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

# Safely write variables to wp-config.php by leveraging base64 to avoid shell expansion issues
DB_NAME_B64=$(echo -n "${db_name}" | base64)
DB_USER_B64=$(echo -n "${db_username}" | base64)
DB_PASS_B64=$(echo -n "${db_password}" | base64)
DB_HOST_B64=$(echo -n "${db_endpoint}" | base64)

# Use unquoted heredoc for shell variable expansion
cat <<EOF_PHP > wp-setup-config.php
<?php
\$db_name = base64_decode('$DB_NAME_B64');
\$db_user = base64_decode('$DB_USER_B64');
\$db_pass = base64_decode('$DB_PASS_B64');
\$db_host = base64_decode('$DB_HOST_B64');

\$config = file_get_contents('wp-config.php');

// Regex to replace the definitions, handling the single quotes in values correctly
\$config = preg_replace("/(define\( 'DB_NAME', ')(.*)('\) ;)/", "\\\${1}" . \$db_name . "\\\${3}", \$config);
\$config = preg_replace("/(define\( 'DB_USER', ')(.*)('\) ;)/", "\\\${1}" . \$db_user . "\\\${3}", \$config);
// For the password, we use addslashes to handle the single quote in '9C#s5\'20Gp'
\$config = preg_replace("/(define\( 'DB_PASSWORD', ')(.*)('\) ;)/", "\\\${1}" . addslashes(\$db_pass) . "\\\${3}", \$config);
\$config = preg_replace("/(define\( 'DB_HOST', ')(.*)('\) ;)/", "\\\${1}" . \$db_host . "\\\${3}", \$config);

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
