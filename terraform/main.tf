terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_iam_role" "lab_app_role" {
  name = "lab-llm-app-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Project = "aws-proven-path-verified-fix"
    Stage   = "before-remediation"
  }
}

# INTENTIONAL MISCONFIGURATION (BEFORE): Full wildcard admin permissions
resource "aws_iam_policy" "lab_overprivileged_policy" {
  name        = "lab-llm-app-policy"
  description = "Intentional Before misconfig: overly permissive IAM policy"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "*"
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lab_attach" {
  role       = aws_iam_role.lab_app_role.name
  policy_arn = aws_iam_policy.lab_overprivileged_policy.arn
}

output "role_name" {
  value = aws_iam_role.lab_app_role.name
}

output "policy_name" {
  value = aws_iam_policy.lab_overprivileged_policy.name
}
