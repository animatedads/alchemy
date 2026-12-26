int main(){ int b[2][3]={{1,2,3},{4,5,6}}; int s=0; for(auto& r:b) for(int x:r) s+=x; std::cout<<s; return 0; }
