#!/bin/bash 

set -euo pipefail


#if [[ $# -lt 5 ]]; then 
#  echo "USAGE: ./.sh <INPUT_DIRECTORY> <OUTPUT_DIRECTORY> <HEMI:rh/lh> <config> <fs license full path>"
#  exit 1
# fi
module load apptainer/1.5.3

RUNTIME=apptainer

INPUT=$1
OUTPUT=$2
HEMI=$3
config=$4
LICENSE=$5
source $config
# LICENSE=/absolute/path/license.txt
SIF=${REPO_DIRECTORY}/containers/purple_mri_${CONTAINER_VERSION}.sif
numThreads=4
test -s "$SIF"
test -d "$INPUT"
test -s "$LICENSE"


chmod -R 774 ${OUTPUT}

# Hard-coded for the ftdc-gpu01 cluster
# export APPTAINERENV_CUDA_VISIBLE_DEVICES=0
export APPTAINERENV_ITK_GLOBAL_DEFAULT_NUMBER_OF_THREADS=${numThreads}
export APPTAINERENV_OMP_NUM_THREADS=${numThreads}

# sha256sum "$SIF" > "${OUTPUT}"/sif.sha256 

# what works for us for dl
#"$RUNTIME" run --containall --cleanenv --nv --pwd /output \
#  --bind "$INPUT:/input:ro" --bind "$OUTPUT:/output:rw" \
#  --env PYTHONUNBUFFERED=1 --env PYTHONDONTWRITEBYTECODE=1 \
#  --env EXVIVO_TIMING_DIR=/output/timings \
#  "$SIF" /bin/bash /src/commands_nnunet_inference.sh \
#  exvivo_dl \
#  --contrast "$CONTRAST" --hemi "$HEMI" --threads ${numThreads} \
#  --input-dir /input --dl-dir /output/dl \
#  2>&1 | tee "$OUTPUT/run.log"


# pulkits full singularity rec
"$RUNTIME" run --cleanenv --nv --pwd /output \
  --bind "$INPUT:/input:ro" --bind "$OUTPUT:/output:rw" \
  --bind "$LICENSE:/license.txt:ro" \
  --env FS_LICENSE=/license.txt  \
  --env PYTHONUNBUFFERED=1 --env PYTHONDONTWRITEBYTECODE=1 \
  --env EXVIVO_TIMING_DIR=/output/timings \
  "$SIF" /bin/bash /src/commands_nnunet_inference.sh \
   exvivo_surface \
  --contrast "$CONTRAST" --hemi "$HEMI" --threads ${numThreads} \
  --input-dir /input --dl-dir /output/dl \
  --surface-dir /output/surface --atlas-output-dir /output/atlases \
  2>&1 | tee "$OUTPUT/run.log"

"$RUNTIME" run --cleanenv --pwd /output \
  --bind "$INPUT:/input:ro" --bind "$OUTPUT:/output:rw" \
  --bind "$LICENSE:/license.txt:ro" --env FS_LICENSE=/license.txt \
  "$SIF" /bin/bash -c '
    set -e
    source /src/purple_surface_environment.sh
    /surface_env/bin/python /src/check_outputs.py \
      --input-dir /input --output-dir /output
  ' 2>&1 | tee "$OUTPUT/check_outputs.log"

end_time=$(date +"%Y-%m-%d %H:%M:%S")
echo "Ended at: ${end_time}"

chgrp -R ftdclpc ${OUTPUT}
chmod -R 774 ${OUTPUT}
