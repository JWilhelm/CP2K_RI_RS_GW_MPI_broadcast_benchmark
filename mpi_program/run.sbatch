#!/bin/bash
#SBATCH -J mr_test -N 4 --exclusive --ntasks-per-node=6 --cpus-per-task=32 --no-requeue -t 0:20:00 -p largemem
source /etc/profile >/dev/null 2>&1; module load chem CP2K/2026.2-foss-2025b-cpu >/dev/null 2>&1
export OMP_NUM_THREADS=1
ibv_devinfo -v -d mlx5_0 2>/dev/null | grep -E "max_mr|fw_ver"; mpirun --version | head -1
for m in buffer direct; do
  timeout 420 srun -n 24 -c 32 --cpu-bind=cores ./bcast_memory_regions $m 868 > $m.out 2>&1
done
