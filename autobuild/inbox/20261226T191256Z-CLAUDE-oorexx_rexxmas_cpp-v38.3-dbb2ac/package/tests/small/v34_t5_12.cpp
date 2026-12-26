int main(){ struct A{int x=1; double y=2;}; A a,b; a.x=5; std::memcpy(&b,&a,sizeof(A)); std::cout<<b.x<<b.y; A c[2]; std::memcpy(c+1,&a,sizeof a); std::cout<<c[1].x<<c[0].x; return 0; }
