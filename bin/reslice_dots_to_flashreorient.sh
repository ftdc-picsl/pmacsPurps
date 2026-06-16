#!/bin/bash

if [[ $# -lt 7 ]]; then
    echo "./reslice_dots_to_flashreorient.sh <t2w_reorient> <t2w_reslice> <t2w_reslice_to_reorient_mat> <t2w_reslice_dots> <flash_reorient> <output_directory> <flash_reorient_dots_out_filename> <scriptsdir>"

    exit 1
fi
module unload python
module unload greedy
module load greedy

t2w_reorient=$1
t2w_reslice=$2
t2w_reslice_to_reorient=$3
t2w_reslice_dots=$4
flash_reorient=$5
outdir=$6
flash_reorient_dots=$7
scriptsdir=$8

if [[ -f $flash_reorient_dots ]] ; then
    echo "$flash_reorient_dots already exist, exiting"
    exit 1
fi

# check for the t2w-reorient flash-reorient warp

flash_warp_i=$(echo $flash_reorient_dots | sed "s/rec-reorient_space-FLASH_cortexdots_final/from-FLASH_to-T2w_warproot/")
flash_warp=`ls ${outdir}/${flash_warp_i} 2> /dev/null`
if [[ ! -f $flash_warp ]] ; then
    echo "no file named ${flash_warp_i} ... making it (slow part)"
    flash_transform_prefix=$(echo $flash_warp_i | sed 's/_warproot//')
    cmd="${scriptsdir}/greedy_flash_to_t2w_organizer.sh ${t2w_reorient} ${flash_reorient} ${outdir} ${flash_transform_prefix} ${scriptsdir}"
    echo $cmd
    $cmd
else
    echo "${flash_warp} found"
    echo "" 
fi 

flash_affine_i=$(echo $flash_warp_i | sed 's/from-FLASH_to-T2w_warproot.nii.gz/from-FLASH_to-T2w_affine.mat/')
flash_affine=`ls ${outdir}/${flash_affine_i} 2> /dev/null`

if [[ -f $flash_affine ]] ; then 
    echo " found affine ${flash_affine} " 
    echo ""
else 
    echo "no affine kind of like ${flash_affine_i} , exiting"
    exit 1
fi

dotstoflash="greedy -d 3 -threads 4 \
    -rf ${flash_reorient} \
    -ri NN \
    -rm ${t2w_reslice_dots} ${outdir}/${flash_reorient_dots} \
    -r  ${flash_affine},-1 ${flash_warp},-64 ${t2w_reslice_to_reorient},-1"
echo ${dotstoflash}
${dotstoflash}

flash_reslice_i=$(echo $flash_reorient_dots | sed "s/rec-reorient_space-FLASH_cortexdots_final/rec-reslice_space-T2w_FLASH/")
flashtodots="greedy -d 3 -threads 4 \
    -rf ${t2w_reslice} \
    -rm ${flash_reorient} ${outdir}/${flash_reslice_i} \
    -r  ${t2w_reslice_to_reorient} ${flash_warp},64 ${flash_affine} "
echo ${flashtodots}
${flashtodots}
