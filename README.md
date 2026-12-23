# kubernetes-1.38-k3d

Manifests, scripts and saved output for a blog post that tries some of the Kubernetes v1.38 features on a local k3d cluster.

The cluster runs `rancher/k3s:v1.38.0-rc3-k3s1` (the server reports v1.38.0-rc3+k3s1, containerd 2.3.8). That is a k3s release candidate, not a GA build. Alpha and some beta features are switched on by hand in `cluster/create.sh`. The GPUs in `dra-partitions` are made-up ResourceSlices and the workloads are `sleep` in busybox, so this says nothing about performance or real hardware. Each test was run once.

## Layout

- `cluster/create.sh` creates the cluster and writes `kubeconfig` in this directory. `~/.kube/config` is not touched.
- `cluster/default-gates.sh` starts a second cluster with no gate flags, prints which gates are on by default, and deletes it.
- `env.sh` points kubectl at the cluster and exits if the context is not `k3d-k138`.
- One folder per test, each with a `run.sh` and its manifests:
  - `pod-resize`
  - `dra-partitions`
  - `ip-validation`
  - `job-gang`
  - `dynamic-pods`
  - `job-failure-names`
  - `kuberc`
  - `stop-signal`
- `results/` has the output of each run.

## Running it

You need Docker and k3d. Download kubectl v1.38.0 into `bin/` and check it against the published checksum:

```
mkdir -p bin
curl -sLo bin/kubectl https://dl.k8s.io/release/v1.38.0/bin/<os>/<arch>/kubectl
curl -sLo bin/kubectl.sha256 https://dl.k8s.io/release/v1.38.0/bin/<os>/<arch>/kubectl.sha256
echo "$(cat bin/kubectl.sha256)  bin/kubectl" | shasum -a 256 -c -
chmod +x bin/kubectl
```

Then:

```
./cluster/create.sh
./pod-resize/run.sh        # and the other folders
k3d cluster delete k138
```

## Not covered

Per-container ulimits: the rc3 apiserver rejected the `ContainerUlimits` gate named in KEP-5758. The `stop-signal` test is kept because the post mentions it. On this build containerd rejected the signal name the kubelet sent, see `results/stop-signal.txt`.
