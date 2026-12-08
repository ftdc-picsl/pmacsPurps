#!/bin/bash

if [[ $# -lt 2 ]] ; then
	echo "./submit_purple_pipeline.sh <filelist.csv> <config>"
    echo "  wrapper for purple mri for ex vivo hemispheres "
    echo "  filelist.csv should be path to a reoriented bids nifti file in /anat/ relative to INPUT in config  and hemisphere (rh or lh)"
	exit 1
fi

scriptsdir=`pwd`

filelist=$1
config=$2

source $config
bindir=`pwd`

logdir=${OUTPUT_BASE}/logs/
if [[ ! -d $logdir ]] ; then 
    mkdir -p $logdir
fi

num_jobs=$(wc -l < ${filelist})

GPU=1

# Submit an array job 
bsub -B -N -J "purple_seg[1-${num_jobs}]%10" \
    -gpu "num=1:mode=exclusive_process:mps=no:gtile=1" \
    -o ${logdir}/sub-%I_purple_mri_${CONTAINER_VERSION}_${CONTRAST}_%J.txt << 'EOF'

#!/bin/bash

line=$(sed -n ${LSB_JOBINDEX}p ${filelist})
    f=$(echo $line | cut -d ',' -f1)
    HEMI=$(echo $line | cut -d ',' -f2)
    dirpart=$(dirname $f)
    filepart=$(basename "$f")
    filestem=$(echo $filepart | sed 's/.nii.gz//')
    t2w_or_flash=$(echo $filepart | rev | cut -d '_' -f1 | rev | sed 's/.nii.gz//')
    reorient=\`ls ${INPUT_BASE}/${f} 2> /dev/null\` 
    if [[ ! -f $reorient ]] ; then echo \"no file named ${INPUT_BASE}/${f} ...exiting\"
        continue 
    fi ;\
    echo \"${reorient} found\" 
    outdirpart=$(echo $dirpart | sed "s/anat/$t2w_or_flash/") 
    OUTPUT=${OUTPUT_BASE}${outdirpart}
    re0000rient=$(echo $f | sed 's/$/_0000.nii.gz/')
    #ln ${reorient} ${INPUT_BASE}/${f}
    ${bindir}/setupPurplemri.sh ${INPUT} ${OUTPUT} ${HEMI} ${config} "
    
