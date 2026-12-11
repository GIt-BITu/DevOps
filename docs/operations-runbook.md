# ShopOps Operations Runbook & Contributing Tips

## 1. Day-2 Operations
- **Trigger On-Demand Status Report Email:**
  ```bash
  aws lambda invoke --profile shopops_core --region us-east-1 \
    --function-name shopops-status-reporter /tmp/status.json && cat /tmp/status.json
  ```
- **Simulate CloudWatch High CPU Alarm:**
  ```bash
  aws cloudwatch set-alarm-state --profile shopops_core --region us-east-1 \
    --alarm-name shopops-worker-high-cpu --state-value ALARM --state-reason "Drill test"
  ```
- **HPA Load Test & Rollback:**
  ```bash
  ./scripts/load-test.sh "$(cd terraform && terraform output -raw alb_url)" 60
  kubectl rollout undo deployment/ui -n retail
  kubectl rollout status deployment/ui -n retail
  ```
- **Mandatory FinOps Cleanup:** Always run `./scripts/cleanup.sh` at the end of a Learner Lab session to destroy resources across all 3 accounts.

## 2. How to Contribute Code & Engineering Tips
1. Review our [Code of Conduct](../CODE_OF_CONDUCT.md) and [Contributing Guide](../CONTRIBUTING.md).
2. Create a feature branch from `master` (`git checkout -b feat/your-feature`).
3. Keep AWS Learner Lab constraints in mind: never commit static AWS keys (use `LabRole` / `LabInstanceProfile` and DynamoDB Resource Policies), keep EBS volumes `<= 35 GB`, and use `amazon`-owned AMIs (`AL2023`).
4. Validate Terraform (`terraform fmt -check && terraform validate`) and Helm templates (`helm lint src/app/chart`) before opening a Pull Request.
