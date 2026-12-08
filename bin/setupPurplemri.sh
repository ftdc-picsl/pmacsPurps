#!/bin/bash 

set -euo pipefail


#if [[ $# -lt 4 ]]; then 
#  echo "USAGE: ./.sh <INPUT_DIRECTORY> <OUTPUT_DIRECTORY> <HEMI:rh/lh> <config> "
#  exit 1
# fi
module load apptainer/1.5.3

RUNTIME=singularity

INPUT=$1
OUTPUT=$2
HEMI=$3
config=$4
source $config
# LICENSE=/absolute/path/license.txt
SIF=${REPO_DIRECTORY}/containers/purple_mri_${CONTAINER_VERSION}.sif
GPU=1

test -s "$SIF"
test -d "$INPUT"
# test -s "$LICENSE"


chmod -R 774 ${OUTPUT}

# sha256sum "$SIF" > "${OUTPUT}"/sif.sha256 


"$RUNTIME" exec --cleanenv --nv --pwd /output \
  --bind "$INPUT:/input:ro" --bind "$OUTPUT:/output:rw" \
  --env "CUDA_VISIBLE_DEVICES=$GPU" \
  --env PYTHONUNBUFFERED=1 --env PYTHONDONTWRITEBYTECODE=1 \
  --env EXVIVO_TIMING_DIR=/output/timings \
  "$SIF" /bin/bash /src/commands_nnunet_inference.sh \
  exvivo_dl \
  --contrast "$CONTRAST" --hemi "$HEMI" --threads 8 \
  --input-dir /input --dl-dir /output/dl \
  2>&1 | tee "$OUTPUT/run.log"


end_time=$(date +"%Y-%m-%d %H:%M:%S")
echo "Ended at: ${end_time}"

chgrp -R ftdclpc ${OUTPUT}
chmod -R 774 ${OUTPUT}
