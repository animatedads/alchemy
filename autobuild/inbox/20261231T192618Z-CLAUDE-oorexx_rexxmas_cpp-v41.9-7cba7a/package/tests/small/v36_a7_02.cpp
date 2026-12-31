 struct M{ long c; explicit M(long x=0):c(x){} friend std::ostream& operator<<(std::ostream& os,const M& m){ char f=os.fill('0'); os<<(m.c<0?"-":"")<<std::abs(m.c)/100<<'.'<<std::setw(2)<<std::abs(m.c)%100; os.fill(f); return os; } };
int main(){ std::cout<<M(5)<<'|'<<std::setw(3)<<7; return 0; }
