# modules/ec2/variables.tf

variable "subnet_id" {
  type        = string
  description = "The subnet ID to deploy the EC2 instance"
}

variable "web_sg_id" {
  type        = string
  description = "The security group ID for the web server"
}

variable "db_name" {
  type        = string
  description = "Database name"
}

variable "db_username" {
  type        = string
  description = "Database username"
}

variable "db_password" {
  type        = string
  description = "Database password"
}

variable "db_endpoint" {
  type        = string
  description = "Database endpoint"
}
