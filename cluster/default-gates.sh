#!/usr/bin/env bash
# Starts a throwaway cluster with no feature-gate flags and prints which of the
# gates used in the tests are on by default.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'k3d cluster delete k138-default > /dev/null 2>&1; rm -rf "$tmp"' EXIT

image=rancher/k3s:v1.38.0-rc3-k3s1
k3d cluster create k138-default --image "$image" --servers 1 --agents 0 \
  --kubeconfig-update-default=false --kubeconfig-switch-context=false \
  --k3s-arg "--disable=traefik@server:0" --k3s-arg "--disable=servicelb@server:0" \
  --wait --timeout 120s > /dev/null 2>&1
k3d kubeconfig write k138-default -o "$tmp/kubeconfig" > /dev/null

{
  echo "# gates on an untouched cluster, no feature-gate flags ($image)"
  KUBECONFIG=$tmp/kubeconfig bin/kubectl get --raw /metrics |
    grep -E '^kubernetes_feature_enabled\{name="(GenericWorkload|WorkloadWithJob|TopologyAwareWorkloadScheduling|DynamicContainers|PodFailurePolicyName|EvictionRequestAPI|DRAPartitionableDevices|PodLevelResources|InPlacePodLevelResourcesVerticalScaling|ContainerStopSignals|StrictIPCIDRValidation)"'
} | tee results/default-gates.txt
