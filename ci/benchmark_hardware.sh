#!/usr/bin/env bash
set -euo pipefail

profile="\${PROFILE:?PROFILE no definido}"
runs="\${RUNS:-3}"
cpu_limit="\${CPU_LIMIT:-0}"
mkdir -p results/ci-benchmark

{
  echo "profile=\${profile}"
  echo "runner=\${RUNNER_NAME:-unknown}"
  echo "date_utc=$(date -u +%FT%TZ)"
  echo "uname=$(uname -a)"
  echo "cpu_model=$(lscpu | awk -F: '/Model name/ {gsub(/^ +/, "", $2); print $2; exit}')"
  echo "cpu_count=$(nproc)"
  echo "compiler=$(gcc --version | head -n1)"
  echo "cpu_limit_percent=\${cpu_limit}"
} | tee "results/ci-benchmark/\${profile}_environment.txt"

printf 'profile,run,elapsed_seconds\n' > "results/ci-benchmark/\${profile}_times.csv"

for run in $(seq 1 "\${runs}"); do
  rm -f results/*.DAT
  start_ns=$(date +%s%N)

  if [ "\${cpu_limit}" -gt 0 ]; then
    cpulimit --limit="\${cpu_limit}" --foreground -- taskset -c 0 ./build/bench/benchmark --all
  else
    taskset -c 0 ./build/bench/benchmark --all
  fi

  end_ns=$(date +%s%N)
  elapsed=$(awk -v start="\${start_ns}" -v end="\${end_ns}" 'BEGIN { printf "%.6f", (end-start)/1000000000 }')
  printf '%s,%s,%s\n' "\${profile}" "\${run}" "\${elapsed}" | tee -a "results/ci-benchmark/\${profile}_times.csv"
done
