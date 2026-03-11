# modules/ebs/main.tf

resource "aws_ebs_volume" "wordpress_data" {
  availability_zone = var.availability_zone
  size              = 10
  type              = "gp3"

  tags = {
    Name = "wordpress-ebs"
  }
}

resource "aws_volume_attachment" "ebs_att" {
  device_name = "/dev/sdf" # Will be mapped to /dev/xvdf in Amazon Linux 2
  volume_id   = aws_ebs_volume.wordpress_data.id
  instance_id = var.instance_id
}
