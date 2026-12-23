#!/usr/bin/env bash
cd "$(dirname "$0")" && . ../env.sh || exit 1

cleanup() {
  kubectl delete -f plain-job.yaml -f gang-job.yaml --ignore-not-found --cascade=foreground > /dev/null 2>&1
}

main() {
  cleanup
  r kubectl get nodes -o custom-columns=NODE:.metadata.name,CPU:.status.allocatable.cpu

  echo; echo '# plain job: 8 pods x 4 CPU'
  r kubectl apply -f plain-job.yaml
  sleep 20
  r kubectl get pods -l job-name=train-plain
  r kubectl delete -f plain-job.yaml --cascade=foreground
  r kubectl get pods

  echo; echo '# gang job, same pods, minCount 8'
  r kubectl apply -f gang-job.yaml
  sleep 20
  r kubectl get pods -l job-name=train-gang
  r kubectl get workloads,podgroups
  echo '+ kubectl get events --field-selector reason=FailedScheduling (last one)'
  kubectl get events --field-selector reason=FailedScheduling -o custom-columns=MESSAGE:.message | tail -1

  echo; echo '# lower minCount to 6'
  r kubectl patch job train-gang --type merge -p '{"spec":{"scheduling":{"schedulingPolicy":{"gang":{"minCount":6}}}}}'
  sleep 20
  r kubectl get pods -l job-name=train-gang
  r kubectl get podgroups

  cleanup
}

main 2>&1 | tee ../results/job-gang.txt
