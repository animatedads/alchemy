 # define X 1
  #  if X
int x = 5;
# else
int x = 6;
#endif /* c */ // d
#
# pragma GCC diagnostic push
%:define Y 2
int main(){ std::cout<<x; return 0; }
