 
int main(){ long double ld = 1.0L / 3; float f = 1.0f / 3; double d = 1.0 / 3; std::cout<<std::setprecision(20)<<f<<' '<<d<<' '<<ld<<' '<<(f == d)<<((double)f == f)<<(float)d; return 0; }
