 struct P{ int n; int m; };
int main(){ P a[2]{{1,2}}; std::cout<<a[1].n<<a[0].m; P b[3]={{1}}; std::cout<<b[0].m<<b[2].n; int c[4]{1}; std::cout<<c[3]; return 0; }
