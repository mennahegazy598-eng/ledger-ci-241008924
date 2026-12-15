#!/usr/bin/env bash

failures=0

check_structure() {
  local dir
  for dir in batches scripts tests/sample_batches; do
    if [[ ! -d "$dir" ]]; then
      echo "[FAIL] Missing directory: $dir" >&2
      failures=$((failures + 1))
    fi
  done
  if [[ ! -f "tests/expected_output.txt" ]]; then
    echo "[FAIL] Missing file: tests/expected_output.txt" >&2
    failures=$((failures + 1))
  fi
}

check_scripts() {
  local script first_line
  shopt -s nullglob
  for script in scripts/*.sh; do
    IFS= read -r first_line < "$script" || first_line=""
    if [[ "$first_line" != "#!/usr/bin/env bash" && "$first_line" != "#!/bin/bash" ]]; then
      echo "[FAIL] Invalid shebang in $script" >&2
      failures=$((failures + 1))
    fi
    if [[ ! -x "$script" ]]; then
      echo "[FAIL] Script not executable: $script" >&2
      failures=$((failures + 1))
    fi
    if ! bash -n "$script" 2>/dev/null; then
      echo "[FAIL] Syntax error in $script" >&2
      failures=$((failures + 1))
    fi
  done
  shopt -u nullglob
}

check_secrets() {
  if grep -rnE --exclude="check_ledger.sh" '(CARD_NUMBER|CVV|SECRET_KEY)=' batches scripts 2>/dev/null; then
    echo "[FAIL] Potential secret pattern detected." >&2
    failures=$((failures + 1))
  fi
}

check_batches() {
  local batch tx_id category status amount extra line_num
  shopt -s nullglob
  for batch in batches/*.csv; do
    if [[ ! -s "$batch" ]]; then
      echo "[FAIL] Empty batch file: $batch" >&2
      failures=$((failures + 1))
      continue
    fi
    line_num=0
    while IFS=, read -r tx_id category status amount extra; do
      line_num=$((line_num + 1))
      [[ -z "${tx_id// }" && -z "${category// }" && -z "${status// }" && -z "${amount// }" && -z "${extra// }" ]] && continue
      if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
        echo "[FAIL] Invalid column count in $batch:$line_num" >&2
        failures=$((failures + 1))
      fi
      if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
        echo "[FAIL] Invalid status '$status' in $batch:$line_num" >&2
        failures=$((failures + 1))
      fi
      if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
        echo "[FAIL] Invalid amount '$amount' in $batch:$line_num" >&2
        failures=$((failures + 1))
      fi
    done < "$batch"
  done
  shopt -u nullglob
}

check_functional_test() {
  if ! diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    echo "[FAIL] Functional test output mismatch." >&2
    failures=$((failures + 1))
  fi
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if (( failures == 0 )); then
  echo "RESULT: ALL CHECKS PASSED!"
  exit 0
else
  echo "RESULT: $failures CHECK(S) FAILED!" >&2
  exit 1
fi
