PROGRAM PRIMES
  INTEGER N, I, J
  LOGICAL PRIME(50)
  N = 50
  PRIME = .TRUE.
  PRIME(1) = .FALSE.
  DO I = 2, N
    IF (PRIME(I)) THEN
      DO J = I*I, N, I
        PRIME(J) = .FALSE.
      END DO
    END IF
  END DO
  WRITE(*,'(A,I3,A)') 'primes to ', N, ':'
  DO I = 2, N
    IF (PRIME(I)) WRITE(*,'(I4)',ADVANCE='NO') I
  END DO
  WRITE(*,*)
  WRITE(*,*) 'count', COUNT(PRIME)
END
