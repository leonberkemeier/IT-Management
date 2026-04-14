terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project = var.project_name
    }
  }
}

module "infrastructure" {
  source       = "./modules/infrastructure"
  project_name = var.project_name
}

module "simulation" {
  source       = "./modules/simulation"
  project_name = var.project_name
  vpc_id       = module.infrastructure.vpc_id
  subnet_id    = module.infrastructure.public_subnet_ids[0]
  alb_dns_name = module.infrastructure.alb_dns_name
}

module "monitoring" {
  source         = "./modules/monitoring"
  project_name   = var.project_name
  alb_arn_suffix = module.infrastructure.alb_arn_suffix
  asg_name       = module.infrastructure.asg_name
  region         = var.aws_region
}
