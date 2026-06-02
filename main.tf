terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = "asdme"
}

variable "aws_region" {
  default = "us-west-2"
}

variable "project_name" {
  default = "asdme-b2c"
}

variable "s3_bucket_name" {
  default = "asd-infinitra"
}

variable "vpc_origin_id" {
  description = "Existing VPC Origin ID from current terraform"
  default     = "vo_3JDwjH3vC5TGTRjHYAx7IJ"
}

variable "alb_dns_name" {
  description = "Existing internal ALB DNS name"
  default     = "internal-asdme-b2c-alb-164951032.us-west-2.elb.amazonaws.com"
}

locals {
  common_tags = {
    Environment        = "Development"
    Application        = var.project_name
    Owner              = "asdme-team"
    DataClassification = "Confidential"
  }
}

# Reference existing S3 bucket
data "aws_s3_bucket" "media" {
  bucket = var.s3_bucket_name
}
