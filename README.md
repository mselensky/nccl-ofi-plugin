# nccl-ofi-plugin

This package is used to build NCCL with the OFI plugin for use at NERSC.
The plugin is provided by AWS at https://github.com/aws/aws-ofi-nccl
with modifications by Jim Dinan at NVIDIA.

Build the plugin with
  > sbatch build_plugin.sh

Run on H100s with
  > sbatch run_tests.sh

# NLR-specific guidance

## Building PyTorch with custom NCCL-ofi plugin on Kestrel

This information is now on our [public documentation website](https://natlabrockies.github.io/HPC/Documentation/Machine_Learning/#installing-pytorch-on-kestrel-with-multi-node-and-gpu-support).
