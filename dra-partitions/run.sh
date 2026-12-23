#!/usr/bin/env bash
cd "$(dirname "$0")" && . ../env.sh || exit 1

show() {
  kubectl get resourceclaims -o custom-columns=CLAIM:.metadata.name,DEVICE:.status.allocation.devices.results[0].device,RESERVED_FOR:.status.reservedFor[0].name
  echo
  kubectl get pods
}

last_event() {
  kubectl get events --field-selector involvedObject.name="$1" -o custom-columns=REASON:.reason,MESSAGE:.message | tail -1
}

cleanup() {
  kubectl delete -f round-1.yaml -f round-2.yaml --ignore-not-found --wait=true > /dev/null 2>&1
  kubectl delete -f resourceslices.yaml -f deviceclass.yaml --ignore-not-found > /dev/null 2>&1
}

main() {
  cleanup
  echo '# counters and devices in one ResourceSlice'
  r kubectl apply -f rejected-single-slice.yaml

  echo; echo '# counters and devices in two ResourceSlices of one pool'
  r kubectl apply -f deviceclass.yaml -f resourceslices.yaml

  echo; echo '# two halves and a quarter'
  r kubectl apply -f round-1.yaml
  sleep 15
  r show
  r last_event pod-quarter

  echo; echo '# free the halves and the quarter, ask for the full GPU and another half'
  r kubectl delete -f round-1.yaml --wait=true
  r kubectl apply -f round-2.yaml
  sleep 15
  r show
  r last_event pod-half-c
  r last_event pod-full

  cleanup
}

main 2>&1 | tee ../results/dra-partitions.txt
