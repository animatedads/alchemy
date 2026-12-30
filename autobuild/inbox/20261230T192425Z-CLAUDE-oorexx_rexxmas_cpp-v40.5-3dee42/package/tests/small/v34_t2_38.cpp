int main(){ enum F{A=1,B=2,C=4}; F f=static_cast<F>(A|C); std::cout<<f<<(f&C); auto g=F(3); std::cout<<g; return 0; }
