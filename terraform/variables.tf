# DONE FOR YOU: the region. verify-teardown.sh reads it from here, so set it only here.
# Add your own variables below (for example, the address that may SSH in).
variable "region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}


variable "vpc_cidr" {
  description = "The VPC CIDR block"
  type        = string
  default     = "10.20.0.0/16"
}

variable "enable_nat" {
  description = "Decides whether NAT is needed or not"
  type        = bool
  default     = false
}

variable "my_ip_cidr" {
  description = "My Local IP CIDR block"
  type        = string
  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0))
    error_message = "Must be a valid IPv4 CIDR block (e.g., 10.0.0.0/32)."
  }
}


variable "db_password" {
  description = "PostgreSQL application database password"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 8
    error_message = "Database password must be at least 16 characters."
  }
}
