#!/bin/bash

if [[ $# -lt 2 ]] ; then
	echo "./bsub_qc_pngs_array.sh <filelist.csv> <config>"
    echo "  wrapper for making QC pngs from purple mri exvivo_dl output"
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

tmpdir=${OUTPUT_BASE}/tmp/
if [[ ! -d $tmpdir ]] ; then 
    mkdir -p $tmpdir
fi

num_jobs=$(wc -l < ${filelist})

export filelist INPUT_BASE OUTPUT_BASE bindir config CONTAINER_VERSION CONTRAST tmpdir

# Submit an array job 
bsub -Ne -J "purple_qc_pngs[1-${num_jobs}]%32" \
    -n 1 -M 8GB  \
    -o ${logdir}/qc_pngs_sub-%I_purple_mri_${CONTAINER_VERSION}_${CONTRAST}_%J.txt << 'EOF'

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
PURPLE_SEG=`ls ${OUTPUT_BASE}/${outdirpart}/dl/12_surface_labels/${filepart} 2> /dev/null`

if [[ ! -f $PURPLE_SEG ]] ; then 
    echo "no file named ${OUTPUT_BASE}/${outdirpart}/dl/12_surface_labels/${filepart} ...exiting"
    exit 1 
fi

OUTPUT=${OUTPUT_BASE}${outdirpart}/dl/13_qc/
if [[ ! -d $OUTPUT ]]; then 
    mkdir -p $OUTPUT
fi

tmpdir_single=${tmpdir}/qc/${outdirpart}/$CONTRAST/
if [[ ! -d $tmpdir_single ]]; then 
    mkdir -p $tmpdir_single
fi

cmd="${bindir}/createPurpleQCpngs.sh ${INPUT_BASE} ${f} ${t2w_or_flash} ${PURPLE_SEG} ${OUTPUT} ${tmpdir_single}"
echo $cmd
$cmd

exit 1
rm ${tmpdir_single}/*
# CONTRAST 
if [[ -d ${tmpdir_single} ]] ; then
    rmdir ${tmpdir_single}
fi
# flash or t2w 
if [[ -d ${tmpdir_single} ]] ; then
    rmdir ${tmpdir_single}
fi
# ses
tmpdir_single=$(dirname $tmpdir_single)
if [[ -d ${tmpdir_single} ]] ; then
    rmdir ${tmpdir_single}
fi
# sub
tmpdir_single=$(dirname $tmpdir_single)
if [[ -d ${tmpdir_single} ]] ; then
    rmdir ${tmpdir_single}
fi

EOF
