# Automated Payment Ledger CI Pipeline (241008924)

Automated CSV payment ledger validation script and GitHub Actions CI gate (ledger-ci-gate).

## Configuration
- Student ID: 241008924 (d = 4)
- High-Value Threshold (HIGH_VALUE_LIMIT): 500 + (4 * 50) = 700

## Local Usage
chmod +x ledger_check.sh
HIGH_VALUE_LIMIT=700 ./ledger_check.sh ledger_sample.csv
