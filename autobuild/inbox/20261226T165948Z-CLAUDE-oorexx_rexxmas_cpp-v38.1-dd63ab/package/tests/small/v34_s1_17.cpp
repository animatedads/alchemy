struct W{ int n=7; friend std::ostream& operator<<(std::ostream& os,const W& w){ os<<std::setw(3)<<w.n; return os; } };
int main(){ W w; std::ostream& o=std::cout; o<<w<<"-"<<std::setw(4)<<w; return 0; }
