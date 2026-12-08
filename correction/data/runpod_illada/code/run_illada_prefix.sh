#!/bin/bash
# iLLaDA-8B-Base sigma on all seven corpora under Ref. [1]'s convention (leading
# space); phase A (autoregressive Delta) skipped. [MASK] of iLLaDA is token 5.
cd "$(dirname "$0")"
SKIP_A=1 LLADA=GSAI-ML/iLLaDA-8B-Base LLADA_MASK=5 bash start_all.sh
