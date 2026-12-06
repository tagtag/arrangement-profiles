#!/bin/bash
# Run on the pod after "runpodctl receive <code>" in /workspace:
#   bash delta1_send/pod_setup_delta1.sh
set -e
cd "$(dirname "$0")"
tar xzf runpod_delta1.tgz
cd runpod_delta1
md5sum -c --quiet MD5SUMS.txt && echo "all bundled files OK"
bash start_delta1.sh
echo "progress: cd $(pwd) && bash status_delta1.sh"
