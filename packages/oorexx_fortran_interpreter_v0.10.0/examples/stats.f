! External library demonstration: USE STATS reaches the host
! library the host registered, and nothing else.
program stats_demo
  use stats
  real :: a(4)
  a = (/ 4.0, 1.0, 3.0, 2.0 /)
  call sort(a)
  write(*,*) a
  write(*,*) mean(a), stdev(a)
  call scale(a, 10.0)
  write(*,*) a
end program stats_demo
