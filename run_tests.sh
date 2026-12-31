#!/bin/sh
# run_tests.sh -- reproduce every session of the manuscript and the regression
# tests, compare with the stored outputs, and run the independent checks.
# Requires Singular (tested with 4.3.2 and 4.4.1) and, for the checks, python3.
# Takes about one minute (redundancy.sing runs six passes of SScomplete).
cd "$(dirname "$0")" || exit 1
status=0
check () {   # $1 folder, $2 script, $3 expected output
  ( cd "$1" && Singular -q "$2" > "$3.new" 2>&1 )
  # lines starting with TIME (running times) are not compared
  grep -v '^TIME' "$1/$3" > "$1/.expected.tmp"; grep -v '^TIME' "$1/$3.new" > "$1/.obtained.tmp"
  if diff -b -q "$1/.expected.tmp" "$1/.obtained.tmp" > /dev/null; then
    echo "[ OK ] $1/$2 reproduces $1/$3"; rm -f "$1/$3.new"
  else
    # liftings are not unique and may differ between Singular versions: if only
    # lifting lines differ, check every printed lifting of the new output
    other=$(diff -b "$1/.expected.tmp" "$1/.obtained.tmp" | grep '^[<>]' | grep -v 'lifting:' | wc -l)
    if [ "$other" -eq 0 ] && command -v python3 > /dev/null && \
       python3 verification/check_session_outputs.py --replace "$1/$3" "$1/$3.new" | tail -1 | grep -q 'ALL CHECKS PASSED'; then
      echo "[ OK ] $1/$2 reproduces $1/$3 up to the choice of liftings (all printed liftings checked)"; rm -f "$1/$3.new"
    else
      echo "[DIFF] $1/$2 differs from $1/$3 (see $1/$3.new)"; status=1
    fi
  fi
  rm -f "$1/.expected.tmp" "$1/.obtained.tmp"
}
check examples examples.sing examples_output.txt
check examples integer_groebner.sing integer_groebner_output.txt
check tests regression.sing regression_output.txt
check examples table1.sing table1_output.txt
check examples remarks.sing remarks_output.txt
check examples redundancy.sing redundancy_output.txt
check verification strong_bases.sing strong_bases_output.txt
if command -v python3 > /dev/null; then
  cd verification || exit 1
  for s in test_sslib.py verify_examples.py controls.py verify_new_examples.py check_session_outputs.py; do
    last=$(python3 "$s" | tail -1)
    echo "[....] verification/$s: $last"
    case "$last" in *FAIL*|*mismatches\ [1-9]*) status=1 ;; esac
  done
  echo "(randomised check: python3 verification/crosscheck_v11.py 300 11 [1])"
fi
exit $status
