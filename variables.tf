variable "project_name" {
  description = "Short name used as the first part of the bucket name. Lower case letters, digits and hyphens only."
  type        = string
  default     = "demo-reports"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$", var.project_name))
    error_message = "project_name must be 3-32 characters of lower case letters, digits and hyphens, and cannot start or end with a hyphen."
  }
}

variable "environment" {
  description = "Environment this bucket belongs to. Part of the bucket name and the tags."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "test", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, test, staging, prod."
  }
}

variable "aws_region" {
  description = "AWS region to create the bucket in."
  type        = string
  default     = "eu-west-1"
}

variable "force_destroy" {
  description = "Allow terraform destroy to delete a bucket that still has objects in it. Leave false unless you mean it: with false, destroy fails while the bucket is not empty, which is the safer default."
  type        = bool
  default     = false
}
