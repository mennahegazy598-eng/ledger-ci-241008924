#!/usr/bin/env bash
set -euo pipefail

FILE="${1:-}"
LIMIT="${HIGH_VALUE_LIMIT:-700}"

if [ -z "$FILE" ] || [ ! -f "$FILE" ]; then
  echo "Usage: $0 <path/to/ledger.csv>" >&2
  exit 2
fi

awk -F"," -v limit="$LIMIT" '
NR == 1 {
  if ($0 != "tx_id,timestamp,account,currency,amount,status,memo") {
    print "ERROR: Invalid CSV header: " $0 > "/dev/stderr"
    exit 1
  }
  next
}
NF != 7 {
  print "ERROR: Line " NR " must have 7 columns" > "/dev/stderr"
  exit 1
}
$1 == "" || $2 == "" || $3 == "" || $4 == "" || $5 == "" || $6 == "" {
  print "ERROR: Missing required field on line " NR > "/dev/stderr"
  exit 1
}
if ($5 !~ /^-?[0-9]+(\.[0-9]+)?$/) {
  print "ERROR: Non-numeric amount on line " NR ": " $5 > "/dev/stderr"
  exit 1
}
if ($6 != "CLEARED" && $6 != "PENDING" && $6 != "FAILED") {
  print "ERROR: Invalid status on line " NR ": " $6 > "/dev/stderr"
  exit 1
}
if ($6 == "CLEARED") {
  cleared_sum += $5
}
abs_amt = ($5 < 0 ? -$5 : $5)
if (abs_amt >= limit) {
  print "HIGH_VALUE: " $1 " account=" $3 " amount=" $5 " status=" $6
  high_value_count++
}
END {
  if (NR > 1) {
    printf "CLEARED_BALANCE: %.2f\n", cleared_sum
    print "HIGH_VALUE_COUNT: " high_value_count + 0
  }
}
' "$FILE"
