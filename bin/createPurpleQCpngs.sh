#!/bin/bash

if [[ $# -lt 5 ]] ; then 
    echo "USAGE: ./createPurpleQCpngs.sh <bids base dir> <reorient file> <T2w or FLASH> <purple seg> <output qc dir> <image temp dir> "
    exit 1
fi

bidsBase=$1 
reorient=$2 
t2w_or_flash=$3
PURPLE_SEG=$4
OUTPUT=$5
tmpdir=$6


module load ANTs


filepart=$(basename "$reorient")
filestem=$(echo $filepart | sed 's/.nii.gz//')

reorient=`ls ${bidsBase}/${reorient} 2> /dev/null `
if [[ ! -f $reorient ]] ; then 
    echo "no file named ${bidsBase}/${reorient} ...exiting"
    exit 1 
fi

echo "${reorient} found"

if [[ ${t2w_or_flash} == "T2w" ]] ; then 
    slice_increment=10
elif [[ ${t2w_or_flash} == "FLASH" ]] ; then 
    slice_increment=17
else 
    echo "t2w_or_flash must be set to T2w or FLASH...insted it is $t2w_or_flash ... exiting"
    exit 1
fi

outRoot=${OUTPUT}/${filestem}
if [[ ! -d ${OUTPUT}/ ]]; then 
    mkdir -p ${OUTPUT}/
fi

tmpRoot=${tmpdir}/${filestem}
if [[ ! -d ${tmpdir}/ ]]; then 
    mkdir -p ${tmpdir}/
fi

purplemask="${tmpRoot}_desc-purplebrain_mask.nii.gz"
if [[ ! -f $purplemask ]] ; then 
    cmd="ThresholdImage 3 $PURPLE_SEG $purplemask 1 Inf 1 0 "
    $cmd
fi

purplesegrgb="${tmpRoot}_rgb.nii.gz"
if [[ ! -f $purplesegrgb ]] ; then 
    cmd="ConvertScalarImageToRGB 3 $PURPLE_SEG $purplesegrgb $purplemask jet "
    echo $cmd
    $cmd
fi 

png_ax="${outRoot}_desc-qcSegPURPLEAx.png"
if [[ ! -f $png_ax ]] ; then 
    cmd="CreateTiledMosaic -i ${reorient} -r $purplesegrgb -x $purplemask -a .3 -s ${slice_increment} -f 1x1 -o $png_ax -d z"
    echo $cmd
    $cmd
fi

png_cor="${outRoot}_desc-qcSegPURPLECor.png"
if [[ ! -f $png_cor ]] ; then 
    CreateTiledMosaic -i ${reorient} -r $purplesegrgb -x $purplemask -a .3 -s ${slice_increment} -g 1 -f 0x1 -o $png_cor -d y
fi

png_ax="${outRoot}_desc-qcAx.png"
if [[ ! -f $png_ax ]] ; then 
    CreateTiledMosaic -i ${reorient} -r $purplesegrgb -a 0 -x $purplemask -s ${slice_increment} -f 1x1 -o $png_ax -d z
fi

png_cor="${outRoot}_desc-qcCor.png"
if [[ ! -f $png_cor ]] ; then 
    CreateTiledMosaic -i ${reorient} -r $purplesegrgb -a 0 -x $purplemask -s ${slice_increment} -g 1 -f 0x1 -o $png_cor -d y
fi

#reslice_filepart=$(basename $reslice | sed 's/_T2w.nii.gz//')
#outResliceRoot=${qcBase}/${dirpart}/${reslice_filepart}

#reslice_mask=${outResliceRoot}_dumbMask.nii.gz
#ThresholdImage 3 $reslice $reslice_mask 1 Inf 0 1
#outResliceRoot=${outResliceRoot}_dumblyMasked

#png_ax="${outResliceRoot}_desc-qcAx.png"
#if [[ ! -f $png_ax ]] ; then 
#    CreateTiledMosaic -i $reslice -x $reslice_mask -r $reslice_mask -a 0 -s 10 -f 1x1 -o $png_ax -d z
#fi

#png_cor="${outResliceRoot}_desc-qcCor.png"
#if [[ ! -f $png_cor ]] ; then 
#    CreateTiledMosaic -i $reslice -x $reslice_mask -r $reslice_mask -a 0 -s 10 -g 1 -f 0x1 -o $png_cor -d y
#fi
