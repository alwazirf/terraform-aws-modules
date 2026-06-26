variable "create" {
  description = "Wheter the create VPC"
  type        = bool
  default     = true
}

variable "region" {
  description = "AWS Region where the resource will be create"
  type        = string
  default     = null
}

variable "vpc_id" {
  description = "VPC ID to attach to"
  type        = string
  default     = null
}

variable "subnet_id" {
  description = "Subnet ID to attach to"
  type        = string
  default     = null
}

variable "cidr_block" {
  description = "Cidr block for VPC"
  type        = list(any)
  default     = ["10.0.0.0/16"]
}

variable "vpc_name" {
  description = "Name for VPC"
  type        = string
  default     = null
}

variable "zns" {
  description = "List of available zones"
  type        = list(any)
  default     = null
}

variable "cidr_block_public1" {
  description = "cidr block for public subnet 1"
  type        = string
  default     = null
}

variable "cidr_block_public2" {
  description = "cidr block for public subnet 2"
  type        = string
  default     = null
}

variable "cidr_block_private1" {
  description = "cidr block for private subnet 1"
  type        = string
  default     = null
}

variable "cidr_block_private2" {
  description = "cidr block for private subnet 2"
  type        = string
  default     = null
}

variable "public_cidr_block" {
  description = "CIDR block for public subnet"
  type        = string
  default     = null
}

variable "dereg-delay" {
  type    = string
  default = "10"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "script_path" {
  type    = string
  default = null
}
