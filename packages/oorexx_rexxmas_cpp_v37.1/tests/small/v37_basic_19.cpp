 
int main(){ int i = 3; int& r = i; int&& rr = 4; const int& cr = 5; r++; rr++; std::cout<<i<<rr<<cr; int& r2 = r; r2 = 9; std::cout<<i; const int& ext = std::max(1, 2); auto&& u = i; u = 1; auto&& w = 6; std::cout<<i<<w; return 0; }
