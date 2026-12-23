# source this file; it points kubectl at the k138 cluster only
root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
export KUBECONFIG=$root/kubeconfig
export PATH=$root/bin:$PATH

# print a command, then run it
r() { printf '+ %s\n' "$*"; "$@"; }

if [ "$(kubectl config current-context 2>/dev/null)" != k3d-k138 ]; then
  echo "kubectl context is not k3d-k138, stopping" >&2
  return 1 2>/dev/null || exit 1
fi
