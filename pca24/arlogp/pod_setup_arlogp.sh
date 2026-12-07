#!/bin/bash
# Run on the pod after "runpodctl receive <code>" in /workspace:
#   bash arlogp_send/pod_setup_arlogp.sh
set -e
cd "$(dirname "$0")"
tar xzf runpod_arlogp.tgz
cd runpod_arlogp
md5sum -c --quiet MD5SUMS.txt && echo "all bundled files OK"
bash start_arlogp.sh
echo "progress: cd $(pwd) && bash status_arlogp.sh"
