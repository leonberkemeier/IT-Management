variable "project_name" {
  description = "Project name for tagging"
  type        = string
  default     = "PredictiveAnalyticsAssignment"
}

variable "vpc_id" {
  description = "VPC ID where the simulation instance will run"
  type        = string
}

variable "subnet_id" {
  description = "Public Subnet ID where the simulation instance will run"
  type        = string
}

variable "alb_dns_name" {
  description = "ALB DNS Name to send requests to"
  type        = string
}
