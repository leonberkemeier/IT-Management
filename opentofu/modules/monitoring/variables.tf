variable "project_name" {
  description = "Project name"
  type        = string
  default     = "PredictiveAnalyticsAssignment"
}

variable "alb_arn_suffix" {
  description = "Application Load Balancer ARN Suffix"
  type        = string
}

variable "asg_name" {
  description = "Auto Scaling Group Name"
  type        = string
}

variable "region" {
  description = "AWS Region"
  type        = string
}
