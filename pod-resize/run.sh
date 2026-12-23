#!/usr/bin/env bash
cd "$(dirname "$0")" && . ../env.sh || exit 1

cgroups() {
  kubectl exec shared-budget -c app -- sh -c 'echo cpu.max=$(cat /sys/fs/cgroup/cpu.max) memory.max=$(cat /sys/fs/cgroup/memory.max)'
}

main() {
  kubectl delete -f pod.yaml --ignore-not-found > /dev/null
  r kubectl apply -f pod.yaml
  r kubectl wait --for=condition=Ready pod/shared-budget --timeout=120s

  echo; echo '# before'
  r cgroups
  r kubectl get pod shared-budget -o jsonpath='{.metadata.uid} {.status.startTime}{"\n"}'

  echo; echo '# resize: cpu limit 400m -> 800m, cpu request 200m -> 400m, memory limit 256Mi -> 512Mi'
  r kubectl patch pod shared-budget --subresource resize --type merge \
    -p '{"spec":{"resources":{"requests":{"cpu":"400m"},"limits":{"cpu":"800m","memory":"512Mi"}}}}'
  sleep 10

  echo; echo '# after'
  r cgroups
  r kubectl get pod shared-budget -o jsonpath='{.metadata.uid} {.status.startTime}{"\n"}'
  r kubectl get pod shared-budget -o jsonpath='{range .status.containerStatuses[*]}{.name} restarts={.restartCount}{"\n"}{end}'
  r kubectl get pod shared-budget -o jsonpath='{.status.resources}{"\n"}'

  echo; echo '# resize to 64 CPUs on nodes with 10'
  echo '+ kubectl patch pod shared-budget --subresource resize ... -v=6'
  kubectl patch pod shared-budget --subresource resize --type merge -v=6 \
    -p '{"spec":{"resources":{"requests":{"cpu":"64"},"limits":{"cpu":"64"}}}}' 2>&1 |
    grep -E 'verb="PATCH"|^Error' | sed -E 's|https://[^/]+|https://<apiserver>|'
  r kubectl get pod shared-budget -o jsonpath='{range .status.conditions[*]}{.type}={.status} {end}{"\n"}'
  r cgroups

  kubectl delete -f pod.yaml --grace-period=1 > /dev/null
}

main 2>&1 | tee ../results/pod-resize.txt
