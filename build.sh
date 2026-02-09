#!/bin/bash
#SBATCH -p debug
#SBATCH -A hpcapps
#SBATCH -t 00:15:00
#SBATCH -N 1
#SBATCH -n 32
#SBATCH --mem-per-cpu=2G
#SBATCH --gpus=1
#SBATCH -o nccl-build-%j.out

# This script will download, patch, build, and install NCCL and AWS-OFI-NCCL.
# NCCL tests can then be built in a container or baremetal for testing.

set -e

# Choices are 'openmpi' or 'cray_mpich'
MPI_TYPE=cray_mpich
if [ $MPI_TYPE == 'openmpi' ]; then
    ml openmpi/4.1.6-nvhpc
    export MPI_HOME=$OPENMPI_ROOT_DIR
    echo "Building with $MPI_TYPE"
elif [ $MPI_TYPE == 'cray_mpich' ]; then
    ml PrgEnv-nvhpc
    export MPI_HOME=$CRAY_MPICH_DIR
    echo "Building with Cray MPICH"
else
    echo "Exiting job. MPI_TYPE must be set to one of 'openmpi' or 'cray_mpich'."
    exit 1
fi
ml cuda/12.4

export INSTALL_DIR=${INSTALL_DIR:-`pwd`/install}
export PLUGIN_DIR=$INSTALL_DIR/plugin
export NCCL_HOME=$INSTALL_DIR
export LIBFABRIC_HOME=/opt/cray/libfabric/1.15.2.0
export GDRCOPY_HOME=/usr

# Kestrel uses H100s. Therefore, we need to target the compute_90/sm_90 NVCC_GENCODE
export MPICH_GPU_SUPPORT_ENABLED=0
export NVCC_GENCODE="-gencode=arch=compute_90,code=sm_90"

export N=$SLURM_NTASKS


export MPICC=$(which nvc)
export CC=/usr/bin/gcc #cc
export CXX=/usr/bin/g++ #CC

echo ========== BUILDING NCCL ==========
if [ ! -e nccl ]; then
    git clone --branch v2.21.5-1 https://github.com/NVIDIA/nccl.git
    cd nccl
    make -j $N PREFIX=$NCCL_HOME src.build
    make PREFIX=$NCCL_HOME install
    cd ..
else
    echo Skipping ... nccl directory already exists
fi

echo ========== BUILDING OFI PLUGIN ==========
if [ ! -e aws-ofi-nccl ]; then
    git clone -b v1.6.0 https://github.com/aws/aws-ofi-nccl.git
    cd aws-ofi-nccl
    ./autogen.sh
    ./configure --with-cuda=$CUDA_HOME --with-libfabric=$LIBFABRIC_HOME --prefix=$PLUGIN_DIR --with-gdrcopy=$GDRCOPY_HOME --disable-tests
    make -j $N install
    cd ..
else
    echo Skipping ... aws-ofi-nccl directory already exists
fi

echo ========== BUILDING NCCL TESTS ==========
if [ ! -e nccl-tests ]; then
    git clone https://github.com/NVIDIA/nccl-tests.git
    cd nccl-tests
    make -j $N MPI=1 #CC=cc CXX=CC
    cd ..
else
    echo Skipping ... nccl-tests directory already exists
fi

echo
echo ========== DONE ==========
echo
echo "NCCL is installed in $NCCL_HOME"
echo "NCCL tests are installed in `pwd`/nccl-tests/build"
echo
