#!/bin/bash
# install_wordpress.sh
# This script installs WordPress, Apache, and PHP on an Amazon Linux 2 or Ubuntu instance.
# It also handles the EBS volume mounting.

set -e # Exit on error

# Wait for the EBS volume to be attached (it can take a few seconds)
# We expect the volume at /dev/xvdf or /dev/sdf
DEVICE="/dev/xvdf"
while [ ! -b $DEVICE ]; do
  echo "Waiting for $DEVICE to be attached..."
  sleep 5
done

# Format the volume if it's empty
if [ -z "$(lsblk -f $DEVICE | grep -v FSTYPE | awk '{print $2}')" ]; then
  echo "Formatting $DEVICE..."
  mkfs -t xfs $DEVICE
fi

# Create mount point and mount the volume
mkdir -p /var/www/html
mount $DEVICE /var/www/html

# Ensure the mount persists across reboots
echo "$DEVICE /var/www/html xfs defaults,nofail 0 2" >> /etc/fstab

# Update and install dependencies (Amazon Linux 2 / RHEL)
yum update -y
amazon-linux-extras install -y php8.1 mariadb10.5
yum install -y httpd mariadb

# Start Apache
systemctl start httpd
systemctl enable httpd

# Download WordPress
cd /tmp
wget https://wordpress.org/latest.tar.gz
tar -xzf latest.tar.gz
cp -rn wordpress/* /var/www/html/
rm -rf wordpress latest.tar.gz

# Set permissions
chown -R apache:apache /var/www/html
chmod -R 755 /var/www/html

# Create wp-config.php (assuming DB variables are passed via sed or environment)
# For the sake of this script, we'll use placeholder or passed variables.
# The EC2 module will render this script with the correct DB details.

cd /var/www/html
cp wp-config-sample.php wp-config.php

sed -i "s/database_name_here/${db_name}/g" wp-config.php
sed -i "s/username_here/${db_username}/g" wp-config.php
sed -i "s/password_here/${db_password}/g" wp-config.php
sed -i "s/localhost/${db_endpoint}/g" wp-config.php

# Add some salt (simplified for the exercise)
# In a production environment, you should use the official WordPress API for salts.
# curl -s https://api.wordpress.org/secret-key/1.1/salt/ >> wp-config.php

echo "WordPress installation complete."
