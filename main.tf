# main.tf

provider "aws" {
  region = var.aws_region
}

module "networking" {
  source = "./modules/networking"
}

module "rds" {
  source      = "./modules/rds"
  subnet_ids  = module.networking.public_subnet_ids
  db_sg_id    = module.networking.db_sg_id
  db_name     = var.db_name
  db_username = var.db_username
  db_password = var.db_password
}

module "ec2" {
  source      = "./modules/ec2"
  subnet_id   = module.networking.public_subnet_ids[0] # Deploy EC2 in the first subnet
  web_sg_id   = module.networking.web_sg_id
  db_name     = var.db_name
  db_username = var.db_username
  db_password = var.db_password
  db_endpoint = module.rds.db_endpoint
}

module "ebs" {
  source            = "./modules/ebs"
  availability_zone = module.ec2.availability_zone
  instance_id       = module.ec2.instance_id
}

output "wordpress_public_ip" {
  value = module.ec2.public_ip
}

output "db_endpoint" {
  value = module.rds.db_endpoint
}
