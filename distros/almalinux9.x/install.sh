#!/bin/bash
set -ex

# Check if arguments are passed
if [ -z "$1" ] || [ -z "$2" ]; then
    echo "Error: Missing arguments. Please provide both GPU type (NVIDIA/AMD) and SKU."
    exit 1
fi

export GPU=$1
export SKU=$2

if [[ "$#" -gt 0 ]]; then
    if [ "$GPU" == "AMD" ]; then
        GPUi="AMD"
        echo "Error: AMD GPU support is not implemented yet for AlmaLinux."
        exit 1
    elif [ "$GPU" != "NVIDIA" ]; then
        echo "Error: Invalid GPU type. Please specify 'NVIDIA' or 'AMD'."
	    exit 1
    fi
fi

export IB=DOCA
if [[ "$#" -gt 2 ]]; then
    IB=$3
    if [ "$IB" != "DOCA" -a "$IB" != "STOCK" ]; then
        echo "Error: Invalid Infiniband type. Only 'DOCA' and 'STOCK' are implemented for this OS."
        exit 1
    fi
fi

export VDI=VGL
if [[ "$#" -gt 3 ]]; then
    VDI=$4
    if [ "$VDI" != VGL -a "$VDI" != DCV -a "$VDI" != BASE -a "$VDI" != NONE ]; then
        echo "Error: Invalid VDI type. Only 'VGL', 'DCV' or 'NONE' are implemented for this OS."
        exit 1
    fi
fi

source ../../utils/set_properties.sh

./install_utils.sh

# Fix legacy SETools version lookup for CycleCloud compatibility
$COMPONENT_DIR/fix_setools_cyclecloud.sh

# install DOCA OFED
if [ "$IB" = DOCA ] ; then
	$COMPONENT_DIR/install_doca.sh
	$COMPONENT_DIR/fix_cifs.sh
else
	$COMPONENT_DIR/install_stockib.sh
fi

# Install CUDA before MPI so HPC-X can rebuild Open MPI with CUDA support.
if [ "$SKU" = "NCv6" ]; then
	$COMPONENT_DIR/install_nvidiagriddriver.sh
else
$COMPONENT_DIR/install_nvidiagpudriver.sh
fi

$COMPONENT_DIR/install_adprereq.sh
$COMPONENT_DIR/install_applprereq.sh
$COMPONENT_DIR/install_vdiprereq.sh

# install PMIX
$COMPONENT_DIR/install_pmix.sh

# install mpi libraries
$COMPONENT_DIR/install_mpis.sh

# install Lustre client (must run after install_doca + install_mpis so the
# build-from-source path can use /usr/src/ofa_kernel/default and HPC-X)
$COMPONENT_DIR/install_lustre_client.sh

# install mpifileutils
$COMPONENT_DIR/install_mpifileutils.sh

# Install NCCL
$COMPONENT_DIR/install_nccl.sh

# Install NVIDIA docker container
#$COMPONENT_DIR/install_docker.sh

# Install DCGM
#$COMPONENT_DIR/install_dcgm.sh

# install AMD tuned libraries
$COMPONENT_DIR/install_amd_libs.sh

# install Intel libraries
$COMPONENT_DIR/install_intel_libs.sh

# cleanup downloaded tarballs - clear some space
rm -rf *.tgz *.bz2 *.tbz *.tar.gz *.run *.deb *_offline.sh
rm -rf /tmp/MLNX_OFED_LINUX* /tmp/*conf*
rm -rf /var/intel/
(
    shopt -s dotglob nullglob
    rm -rf -- /var/cache/* || true
    rm -Rf -- */ || true
)

# optimizations
$COMPONENT_DIR/hpc-tuning.sh

# install Azure Linux Agent
$COMPONENT_DIR/install_waagent.sh

# install diagnostic script
$COMPONENT_DIR/install_diagnostics.sh

# Install AZNFS Mount Helper
$COMPONENT_DIR/install_aznfs.sh

# install monitor tools
$COMPONENT_DIR/install_monitoring_tools.sh

# install persistent rdma naming
$COMPONENT_DIR/install_azure_persistent_rdma_naming.sh

# copy test file
$COMPONENT_DIR/copy_test_file.sh

# install Azure/NHC Health Checks
#$COMPONENT_DIR/install_health_checks.sh "$GPU"

# write kernel and OS version metadata
$COMPONENT_DIR/write_kernel_os_version.sh

$COMPONENT_DIR/install_azsecpack_prereqs.sh

# disable cloud-init
$COMPONENT_DIR/disable_cloudinit.sh

# SKU Customization
$COMPONENT_DIR/setup_sku_customizations.sh

# scan vulnerabilities using Trivy
$COMPONENT_DIR/trivy_scan.sh

# add interface rules
./network-config.sh

$COMPONENTS_DIR/fix_initramfs.sh

# clear history
# Uncomment the line below if you are running this on a VM
# $UTILS_DIR/clear_history.sh
