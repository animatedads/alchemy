int main(){ std::istringstream ss("99999999999 5"); int a=3; ss>>a; std::cout<<a<<ss.fail(); ss.clear(); ss>>a; std::cout<<a; return 0; }
