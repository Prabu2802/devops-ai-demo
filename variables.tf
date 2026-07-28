variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Optional key pair name to attach to the instance (leave empty to not attach)"
  type        = string
  default     = ""
}
