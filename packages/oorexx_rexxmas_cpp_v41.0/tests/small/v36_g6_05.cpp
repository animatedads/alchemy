 std::vector<int> g(std::string_view p){ const int* n=nullptr; for(char c:p){ if(c=='x') return {}; } return {1,2}; }
int main(){ for(const char* p:{"te","i",""}){ for(int x:g(p)) std::cout<<x; } return 0; }
