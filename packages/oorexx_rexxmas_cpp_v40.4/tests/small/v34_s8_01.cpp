constexpr int N=3; using Mat=std::array<std::array<double,N>,N>; Mat tr(Mat m){ for(int i=0;i<N;++i) for(int j=i+1;j<N;++j) std::swap(m[i][j],m[j][i]); return m; }
int main(){ Mat m{{{1,2,3},{4,5,6},{7,8,10}}}; std::cout<<m[0][2]; Mat t=tr(m); std::cout<<t[0][2]; return 0; }
