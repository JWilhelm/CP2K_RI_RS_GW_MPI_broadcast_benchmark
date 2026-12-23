! Broadcast n_block matrices of 101 MB (Z(q) of ZnO, RI_AO_RATIO 6) among all ranks and print the number of
! memory regions registered on the InfiniBand adapter of the node of rank 0 ("rdma resource show").
! Argument 1: "direct" = broadcast into the final array, "buffer" = broadcast through one reused matrix.
! Argument 2: number of matrices.
PROGRAM bcast_memory_regions
   USE mpi_f08
   IMPLICIT NONE
   INTEGER, PARAMETER :: dp = KIND(1.0D0), n_grid = 4580, n_ri = 1373
   COMPLEX(dp), ALLOCATABLE :: z(:, :, :), block(:, :)
   CHARACTER(LEN=16) :: mode, arg
   INTEGER :: n_block, i, rank, n_rank, n_wrong, u
   REAL(dp) :: t0
   CALL MPI_Init()
   CALL MPI_Comm_rank(MPI_COMM_WORLD, rank)
   CALL MPI_Comm_size(MPI_COMM_WORLD, n_rank)
   CALL GET_COMMAND_ARGUMENT(1, mode)
   CALL GET_COMMAND_ARGUMENT(2, arg)
   READ (arg, *) n_block
   ALLOCATE (z(n_grid, n_ri, n_block), block(n_grid, n_ri))
   n_wrong = 0
   t0 = MPI_Wtime()
   DO i = 1, n_block
      IF (mode == 'direct') THEN
         IF (rank == MODULO(i, n_rank)) z(:, :, i) = CMPLX(i, rank, dp)
         CALL MPI_Bcast(z(:, :, i), n_grid*n_ri, MPI_DOUBLE_COMPLEX, MODULO(i, n_rank), MPI_COMM_WORLD)
      ELSE
         IF (rank == MODULO(i, n_rank)) block(:, :) = CMPLX(i, rank, dp)
         CALL MPI_Bcast(block, n_grid*n_ri, MPI_DOUBLE_COMPLEX, MODULO(i, n_rank), MPI_COMM_WORLD)
         z(:, :, i) = block
      END IF
      IF (z(1, 1, i) /= CMPLX(i, MODULO(i, n_rank), dp) .OR. z(n_grid, n_ri, i) /= z(1, 1, i)) n_wrong = n_wrong + 1
      IF (rank == 0 .AND. (MODULO(i, 50) == 0 .OR. i == 1)) THEN
         WRITE (*, '(A,I5,A,F8.1)') TRIM(mode)//' matrices', i, '  seconds', MPI_Wtime() - t0
         FLUSH (6)
         CALL EXECUTE_COMMAND_LINE("(/usr/sbin/rdma resource show || rdma resource show) 2>/dev/null | grep mlx5_0; "// &
                                   "grep VmPin /proc/$PPID/status")
      END IF
   END DO
   CALL MPI_Allreduce(MPI_IN_PLACE, n_wrong, 1, MPI_INTEGER, MPI_SUM, MPI_COMM_WORLD)
   IF (rank == 0) WRITE (*, '(A,I6,A,F8.1)') TRIM(mode)//' done, wrong matrices on all ranks', n_wrong, '  total seconds', MPI_Wtime() - t0
   CALL MPI_Finalize()
END PROGRAM
