#!/bin/bash

if [[ $# -lt 3 ]] ; then
	echo "./submit_purple_pipeline.sh <filelist.csv> <config> <abs path to fs license file>"
    echo "  wrapper for purple mri for ex vivo hemispheres "
    echo "  filelist.csv should be path to a reoriented bids nifti file in /anat/ relative to INPUT in config  and hemisphere (rh or lh)"
	exit 1
fi

scriptsdir=`pwd`

filelist=$1
config=$2
LICENSE=$3

source $config
bindir=`pwd`

logdir=${OUTPUT_BASE}/logs/
if [[ ! -d $logdir ]] ; then 
    mkdir -p $logdir
fi

tmpdir=${OUTPUT_BASE}/tmp/
if [[ ! -d $tmpdir ]] ; then 
    mkdir -p $tmpdir
fi

num_jobs=$(wc -l < ${filelist})

export filelist INPUT_BASE OUTPUT_BASE bindir config CONTAINER_VERSION CONTRAST tmpdir LICENSE

# Submit an array job 
bsub -Ne -J "purple_surf[1-${num_jobs}]%10" \
    -M 16GB -n 8 \
    -o ${logdir}/sub-%I_purple_surfer_${CONTAINER_VERSION}_${CONTRAST}_%J.txt << 'EOF'

#!/bin/bash

line=$(sed -n ${LSB_JOBINDEX}p ${filelist})
f=$(echo $line | cut -d ',' -f1)
HEMI=$(echo $line | cut -d ',' -f2)
if [[ $HEMI == "L" ]]; then 
    HEMI=lh
fi
if [[ $HEMI == "R" ]]; then 
    HEMI=rh
fi
dirpart=$(dirname $f)
filepart=$(basename "$f")
filestem=$(echo $filepart | sed 's/.nii.gz//')
t2w_or_flash=$(echo $filepart | rev | cut -d '_' -f1 | rev | sed 's/.nii.gz//')
reorient=`ls ${INPUT_BASE}/${f} 2> /dev/null `
if [[ ! -f $reorient ]] ; then 
    echo "no file named ${INPUT_BASE}/${f} ...exiting"
    exit 1 
fi
echo "${reorient} found"
outdirpart=$(echo $dirpart | sed "s/anat/$t2w_or_flash/") 
OUTPUT=${OUTPUT_BASE}${outdirpart}
if [[ ! -d $OUTPUT ]]; then 
    mkdir -p $OUTPUT
fi
re0000rient=$(echo $filepart | sed 's/.nii.gz$/_0000.nii.gz/')
tmpdir=${tmpdir}/${CONTRAST}/${outdirpart}
if [[ ! -d $tmpdir ]]; then 
    mkdir -p $tmpdir
fi
cp ${reorient} ${tmpdir}/${re0000rient}
cmd="${bindir}/setupPurplemri.sh ${tmpdir} ${OUTPUT} ${HEMI} ${config}"
echo $cmd
$cmd

if [[ -f ${tmpdir}/${re0000rient} ]] ; then
    rm ${tmpdir}/${re0000rient}
fi
# anat 
if [[ -d ${tmpdir} ]] ; then
    rmdir ${tmpdir}
fi
# ses
tmpdir=$(dirname $tmpdir)
if [[ -d ${tmpdir} ]] ; then
    rmdir ${tmpdir}
fi
# sub
tmpdir=$(dirname $tmpdir)
if [[ -d ${tmpdir} ]] ; then
    rmdir ${tmpdir}
fi

EOF
