 struct P{ int x,y; }; struct S{ static constexpr int a[3]={1,2}; static constexpr int b[2][2]={{1,2},{3,4}}; static int g(int i,int j){ return b[i][j]; } static constexpr P n[]={{1,2},{3,4},{5,6}}; static inline const char* m[]={"p","q"}; static inline int c[2]{1,2}; };
int main(){ std::cout<<S::a[1]<<S::g(1,0)<<S::n[2].x<<S::m[1]; S::c[0]=9; std::cout<<S::c[0]; return 0; }
