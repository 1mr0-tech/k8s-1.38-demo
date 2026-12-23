#!/usr/bin/env bash
cd "$(dirname "$0")" && . ../env.sh || exit 1

add='[{"op":"add","path":"/spec/containers/-","value":{"name":"task","image":"busybox:1.37","command":["sh","-c","echo hello from a container added to a running pod; sleep 3600"]}}]'
remove='[{"op":"remove","path":"/spec/containers/1"}]'

main() {
  kubectl delete -f pod.yaml --ignore-not-found > /dev/null
  r kubectl apply -f pod.yaml
  r kubectl wait --for=condition=Ready pod/agent-host --timeout=90s
  r kubectl get pod agent-host -o jsonpath='{.spec.containers[*].name}{"\n"}'

  echo; echo '# add a container with a normal patch'
  r kubectl patch pod agent-host --type json -p "$add"

  echo; echo '# add it through the dynamic subresource'
  r kubectl patch pod agent-host --subresource dynamic --type json -p "$add"
  sleep 10
  r kubectl get pod agent-host -o jsonpath='{range .status.containerStatuses[*]}{.name} ready={.ready} restarts={.restartCount}{"\n"}{end}'
  r kubectl logs agent-host -c task

  echo; echo '# remove it again'
  r kubectl patch pod agent-host --subresource dynamic --type json -p "$remove"
  sleep 8
  r kubectl get pod agent-host -o jsonpath='{.spec.containers[*].name}{"\n"}'

  kubectl delete -f pod.yaml --grace-period=1 > /dev/null
}

main 2>&1 | tee ../results/dynamic-pods.txt
