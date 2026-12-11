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

resource "aws_secretsmanager_secret" "lab_llm_api_key" {
  # checkov:skip=CKV_AWS_149:Home lab uses AWS-managed key to avoid KMS CMK $1/mo charge
  # checkov:skip=CKV2_AWS_57:Dummy lab secret torn down immediately after CI verification
  name                    = "lab-llm-api-key-demo"
  description             = "Dummy LLM API key stored in Secrets Manager for home lab remediation"
  recovery_window_in_days = 0

  tags = {
    Project = "aws-proven-path-verified-fix"
    Stage   = "after-remediation"
  }
}

resource "aws_secretsmanager_secret_version" "lab_llm_api_key_value" {
  secret_id     = aws_secretsmanager_secret.lab_llm_api_key.id
  secret_string = jsonencode({ api_key = "dummy-placeholder-value-for-lab" })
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
    Stage   = "after-remediation"
  }
}

# REMEDIATION (AFTER): Least-privilege access to one specific secret only
resource "aws_iam_policy" "lab_least_privilege_policy" {
  name        = "lab-llm-app-least-privilege-policy"
  description = "Least-privilege IAM policy scoped to reading one Secrets Manager secret"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ReadOnlySingleLabSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = aws_secretsmanager_secret.lab_llm_api_key.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lab_attach" {
  role       = aws_iam_role.lab_app_role.name
  policy_arn = aws_iam_policy.lab_least_privilege_policy.arn
}

output "role_name" {
  value = aws_iam_role.lab_app_role.name
}

output "policy_name" {
  value = aws_iam_policy.lab_least_privilege_policy.name
}

output "secret_name" {
  value = aws_secretsmanager_secret.lab_llm_api_key.name
}
