#!/usr/bin/env bash
cd "$(dirname "$0")" && . ../env.sh || exit 1

delete_and_log() {
  kubectl logs -f "$1" > /tmp/"$1".log 2>&1 &
  logs=$!
  sleep 1
  r kubectl delete pod "$1"
  wait $logs 2> /dev/null
  echo "# log of $1 during shutdown"
  cat /tmp/"$1".log
}

main() {
  kubectl delete -f pods.yaml --ignore-not-found > /dev/null
  r kubectl apply -f pods.yaml
  r kubectl wait --for=condition=Ready pod/with-stop-signal pod/without-stop-signal --timeout=90s
  node=$(kubectl get pod with-stop-signal -o jsonpath='{.spec.nodeName}')
  echo
  delete_and_log without-stop-signal
  echo
  delete_and_log with-stop-signal
  echo
  echo "# containerd log on $node"
  docker exec "$node" grep 'failed to parse stop signal' /var/lib/rancher/k3s/agent/containerd/containerd.log | tail -1
}

main 2>&1 | tee ../results/stop-signal.txt
