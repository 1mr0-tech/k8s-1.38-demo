#!/usr/bin/env bash
# k3d cluster on Kubernetes v1.38.0-rc1 with the alpha/beta gates the tests need.
# The kubeconfig goes to ./kubeconfig, ~/.kube/config is left alone.
set -euo pipefail
cd "$(dirname "$0")/.."

image=rancher/k3s:v1.38.0-rc3-k3s1
scheduler_gates=GenericWorkload=true,WorkloadWithJob=true,TopologyAwareWorkloadScheduling=true
control_plane_gates=$scheduler_gates,DynamicContainers=true,PodFailurePolicyName=true,EvictionRequestAPI=true
kubelet_gates=DynamicContainers=true

k3d cluster create k138 --image "$image" --servers 1 --agents 2 \
  --kubeconfig-update-default=false --kubeconfig-switch-context=false \
  --k3s-arg "--disable=traefik@server:0" \
  --k3s-arg "--disable=servicelb@server:0" \
  --k3s-arg "--kube-apiserver-arg=feature-gates=$control_plane_gates@server:0" \
  --k3s-arg "--kube-apiserver-arg=runtime-config=scheduling.k8s.io/v1beta1=true,scheduling.k8s.io/v1alpha3=true@server:0" \
  --k3s-arg "--kube-scheduler-arg=feature-gates=$scheduler_gates@server:0" \
  --k3s-arg "--kube-controller-manager-arg=feature-gates=$control_plane_gates@server:0" \
  --k3s-arg "--kubelet-arg=feature-gates=$kubelet_gates@all:*" \
  --wait --timeout 120s
k3d kubeconfig write k138 -o kubeconfig > /dev/null

# pull the test image once so the tests do not wait on image pulls
docker pull -q busybox:1.37 > /dev/null
k3d image import busybox:1.37 -c k138 > /dev/null

. ./env.sh
{
  r kubectl version
  r kubectl get nodes -o wide
  echo '+ kubectl get --raw /metrics | grep kubernetes_feature_enabled (selected gates)'
  kubectl get --raw /metrics | grep -E '^kubernetes_feature_enabled\{name="(GenericWorkload|WorkloadWithJob|TopologyAwareWorkloadScheduling|DynamicContainers|PodFailurePolicyName|EvictionRequestAPI|DRAPartitionableDevices|PodLevelResources|InPlacePodLevelResourcesVerticalScaling|ContainerStopSignals|StrictIPCIDRValidation)"'
} 2>&1 | tee results/cluster.txt
