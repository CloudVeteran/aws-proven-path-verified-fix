# AWS Proven Attack Path to Verified Fix (Home Lab)

A self-directed home lab built with Terraform, AWS, and GitHub Actions to demonstrate an automated **detect -> remediate -> verify** security loop across Infrastructure as Code (IaC), secret scanning, and live cloud posture checks.

## Lab Objective

Reproduce two common cloud security findings (an over-privileged IAM policy and an exposed LLM API key in configuration), prove both findings automatically in CI/CD, push a least-privilege remediation, and verify all three scanners pass before tearing down all cloud resources.

## Before: Intentional Misconfigurations

- **IAM (`terraform/main.tf`):** Configured an IAM role (`lab-llm-app-role`) with a customer-managed policy (`lab-llm-app-policy`) granting `"Action": "*"` and `"Resource": "*"`.
- **Exposed Credential (`app/llm_config.env`):** Planted a clearly labeled dummy API key (`sk-proj-...`, not a real key) in a plaintext config file.

### Automated Detection Results (CI Run #3: All 3 Failed)

| Scanner | Scope | Before Result | Key Finding |
| :--- | :--- | :--- | :--- |
| **Checkov** (v3.4.14) | Terraform IaC (`terraform/`) | FAIL (9 failed, 7 passed) | `CKV_AWS_62`, `CKV_AWS_63`, `CKV_AWS_289`, `CKV_AWS_290`, `CKV_AWS_355` on wildcard IAM policy |
| **Gitleaks** (v8.21.2) | Repo working tree | FAIL (1 leak found) | `generic-api-key` in `app/llm_config.env` line 4 (entropy 5.37, value redacted in CI logs) |
| **Prowler** (v5.55.0) | Live AWS IAM (`us-east-1`) | FAIL (1 High finding, exit code 3) | `iam_customer_attached_policy_no_administrative_privileges` (CIS AWS 1.16) |

## After: Remediation and Verification

- **Least-Privilege IAM:** Replaced the wildcard policy with `lab-llm-app-least-privilege-policy`, allowing only `secretsmanager:GetSecretValue` scoped to the exact ARN of a single secret.
- **Secrets Management:** Moved the dummy placeholder value into AWS Secrets Manager (`lab-llm-api-key-demo`) with `recovery_window_in_days = 0` for clean teardown, and removed the hardcoded key from `app/llm_config.env`.
- **Documented Policy Exceptions:** Added inline Checkov justifications on the lab secret for KMS CMK (`CKV_AWS_149`, avoids $1/mo KMS key cost in a short lab) and automatic rotation (`CKV2_AWS_57`, torn down immediately after verification).

### Re-Scan Results (CI Run #4: All 3 Passed)

| Scanner | After Result |
| :--- | :--- |
| **Checkov** | PASS |
| **Gitleaks** | PASS (0 leaks) |
| **Prowler** | PASS (0 High findings) |

## Evidence

Screenshots from the GitHub Actions runs, stored in the repository root:

- [01-before-ci-summary.png](01-before-ci-summary.png): Before, CI Run #3 summary. Checkov, Gitleaks, and Prowler all failed on the intentional misconfigurations.
- [02-before-checkov.png](02-before-checkov.png): Before, Checkov IaC scan log showing 9 failed checks on the wildcard IAM policy `aws_iam_policy.lab_overprivileged_policy`.
- [03-before-gitleaks.png](03-before-gitleaks.png): Before, Gitleaks secret scan log showing 1 leak (`generic-api-key`) in `app/llm_config.env` line 4, with the value redacted.
- [04-before-prowler-redacted.png](04-before-prowler-redacted.png): Before, Prowler AWS IAM scan log showing 1 High `FAIL` for `iam_customer_attached_policy_no_administrative_privileges`. Account identifiers are redacted.
- [05-after-ci-summary.png](05-after-ci-summary.png): After, CI Run #4 summary. Checkov, Gitleaks, and Prowler all passed after the least-privilege remediation.

## Compliance Mapping

- **CIS AWS Foundations Benchmark 1.16:** Ensure IAM policies that allow full `*:*` administrative privileges are not attached.
- **SOC 2 CC6.1 / CC6.3:** Logical access controls and least-privilege role scoping.
- **NIST SP 800-53 AC-6 / IA-5:** Least privilege and authenticator/secret management.

## Cost Guardrails and Teardown

- Scoped to `us-east-1` using IAM (free) and a short-lived dummy Secrets Manager secret configured with `recovery_window_in_days = 0`.
- Ran `terraform destroy` immediately after CI Run #4 passed (5 resources destroyed).
- Verified zero remaining lab resources via `aws secretsmanager list-secrets --include-planned-deletion` (`[]`) and `aws iam get-role` (`NoSuchEntity`).
- Deleted temporary AWS credentials from GitHub Actions repository secrets after verification.
