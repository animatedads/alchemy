 struct Q{ int x=0,y=0; }; struct P{ int a; Q q; };
int main(){ P p{1,{2,3}}; auto [a,b]=p; b.x=9; std::cout<<a<<b.x<<p.q.x; P q=p; q.q.y=7; std::cout<<p.q.y<<q.q.y; P r{.a=4,.q={.y=5}}; std::cout<<r.a<<r.q.x<<r.q.y; P arr[2]{{1,{1,1}}}; std::cout<<arr[1].a<<arr[0].q.y; return 0; }
