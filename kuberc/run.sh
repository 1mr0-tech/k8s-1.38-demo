#!/usr/bin/env bash
cd "$(dirname "$0")" && . ../env.sh || exit 1

rc=/tmp/kuberc-demo
printf 'apiVersion: kubectl.config.k8s.io/v1\nkind: Preference\n' > $rc

main() {
  r kubectl --kuberc $rc kuberc set --section defaults --command get --option output=wide
  r kubectl --kuberc $rc kuberc set --section aliases --name gn --command get --prependarg nodes --option output=name
  r cat $rc

  echo; echo '# default flag applied'
  r kubectl --kuberc $rc get nodes
  echo; echo '# a flag on the command line wins'
  r kubectl --kuberc $rc get nodes -o name
  echo; echo '# alias, with --kuberc before the alias name'
  r kubectl --kuberc $rc gn
  echo; echo '# alias, with the KUBERC variable'
  echo "+ KUBERC=$rc kubectl gn"
  KUBERC=$rc kubectl gn

  echo; echo '# v1 allowlist entry that still uses name'
  printf 'apiVersion: kubectl.config.k8s.io/v1\nkind: Preference\ncredentialPluginPolicy: Allowlist\ncredentialPluginAllowlist:\n- name: gke-gcloud-auth-plugin\n' > $rc.bad
  r kubectl --kuberc $rc.bad get nodes
  rm -f $rc $rc.bad
}

main 2>&1 | tee ../results/kuberc.txt
