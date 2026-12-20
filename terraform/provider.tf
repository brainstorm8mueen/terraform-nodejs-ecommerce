terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region              = "us-east-1"
  profile             = "herox-lab"
  allowed_account_ids = ["960346386867"]

  default_tags {
    tags = {
      Project     = "HeroX-Ecommerce"
      Environment = "SkillTest"
      ManagedBy   = "Terraform"
    }
  }
}
