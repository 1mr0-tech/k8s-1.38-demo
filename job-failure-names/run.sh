#!/usr/bin/env bash
cd "$(dirname "$0")" && . ../env.sh || exit 1

main() {
  kubectl delete -f job.yaml --ignore-not-found > /dev/null
  r kubectl apply -f job.yaml
  r kubectl wait --for=condition=Failed job/named-rules --timeout=90s
  r kubectl get job named-rules -o jsonpath='{range .status.conditions[*]}{.type}: {.reason}: {.message}{"\n"}{end}'
  kubectl delete -f job.yaml --cascade=foreground > /dev/null
}

main 2>&1 | tee ../results/job-failure-names.txt
