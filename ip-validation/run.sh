#!/usr/bin/env bash
cd "$(dirname "$0")" && . ../env.sh || exit 1

host_alias() {
  echo "+ hostAliases ip: $1"
  kubectl apply --dry-run=server -f - 2>&1 <<YAML
apiVersion: v1
kind: Pod
metadata: {name: ip-test}
spec:
  hostAliases: [{ip: "$1", hostnames: ["demo.local"]}]
  containers: [{name: c, image: busybox:1.37, command: ["sleep", "60"]}]
YAML
}

source_range() {
  echo "+ loadBalancerSourceRanges: $1"
  kubectl apply --dry-run=server -f - 2>&1 <<YAML
apiVersion: v1
kind: Service
metadata: {name: cidr-test}
spec:
  type: LoadBalancer
  loadBalancerSourceRanges: ["$1"]
  ports: [{port: 80}]
YAML
}

main() {
  host_alias 012.000.001.002
  host_alias ::ffff:1.2.3.4
  host_alias 5.6.7.8
  source_range 192.12.2.8/24
  source_range 192.12.2.0/24
}

main 2>&1 | tee ../results/ip-validation.txt
