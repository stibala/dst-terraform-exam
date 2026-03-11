# modules/ebs/variables.tf

variable "availability_zone" {
  type        = string
  description = "The AZ where the EBS volume should be created (must match EC2 AZ)"
}

variable "instance_id" {
  type        = string
  description = "The ID of the EC2 instance to attach the volume to"
}
