# Hang of large RI-RS G₀W₀ runs with k-points in MPI broadcasts (CP2K)

Large periodic RI-RS G₀W₀ runs hung at the start of χ(iτ) with `UCX ERROR ibv_reg_mr(..., length=65536, ...) failed: Cannot allocate memory`. The RI fit matrices Z(q) were broadcast directly into their places in one large array. Open MPI splits a broadcast into pieces of 64 KB, UCX registers the memory of each piece at the InfiniBand adapter and keeps the registration, and the adapter accepts only a few million of them. The fix broadcasts every matrix through one reused buffer and copies it into the array.

All runs: Otus cluster (PC2 Paderborn), Open MPI 5.0.8, UCX 1.19.0, 4 nodes with 6 MPI ranks or 3 nodes with 12 MPI ranks.

## `mpi_program/`: small MPI program without CP2K

`bcast_memory_regions.f90` broadcasts 868 matrices of 101 MB on 4 nodes with 6 MPI ranks each. Registrations on one node (`rdma resource show`, value `mr`):

| Matrices broadcast | directly into the final array (`direct.out`) | through one reused buffer (`buffer.out`) |
|---|---|---|
| 1 | 18596 | 18584 |
| 50 | 921764 | 18584 |
| 100 | 1843364 | 18584 |
| 150 | 2764964 | 18584 |
| 200 | 3686564 | 18584 |
| 868 | not reached: error above, then no progress | 18584 |
| time per matrix | 1.4 s | 0.04 s |

## All-electron ZnO, zinc blende, G₀W₀@PBE, k-mesh `12x12x12`

| Run | Folder | Result | G₀W₀ gap (eV) | HF gap indirect / direct (eV) | χ(iτ) routine `compute_chi` (s) | Whole run (h:min:s) |
|---|---|---|---|---|---|---|
| 1373 RI functions, 4 nodes x 6 ranks | `ZnO_RI_AO_RATIO_6/before` | hangs | - | - | - | - |
| same, other nodes | `ZnO_RI_AO_RATIO_6/before_other_nodes` | hangs | - | - | - | - |
| same, with the fix | `ZnO_RI_AO_RATIO_6/with_fix` | finishes | 2.578 | 10.034 / 10.055 | see output | 1:13:29 |
| 690 RI functions, 3 nodes x 12 ranks | `ZnO_RI_AO_RATIO_3/before` | finishes | 2.576 | 10.034 / 10.055 | 308 | 0:45:05 |
| same, with the fix | `ZnO_RI_AO_RATIO_3/with_fix` | finishes | 2.576 | 10.034 / 10.055 | 245 | 0:42:38 |

`before` and `with_fix` are the CP2K master e929ce674 with the pull requests cp2k/cp2k#7256 and cp2k/cp2k#7321, without and with the fix. `registrations_per_node.txt`: registrations on every node every 10 s; with 1373 RI functions the fix keeps them below 108000, the hanging run had 3.3 million. Outputs are compressed with gzip; cluster paths and user names are replaced by placeholders. The basis set is in `basis/`.

## Regression tests

168 of 168 tests of 8 GW and RI-RS test directories are correct with the CP2K master 43bb343d36 and with the fix on top of it, and all printed values are identical.
