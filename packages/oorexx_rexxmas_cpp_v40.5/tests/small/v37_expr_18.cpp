 
int main(){ int x = 3; std::cout<<x++<<x<<++x<<x--<<--x<<-x<<+x<<!x<<~x; double d = 1.5; std::cout<<d++<<++d<<d--; bool b = false; char c = 'a'; ++c; c++; std::cout<<c; int* p = &x; (*p)++; ++*p; std::cout<<x; std::vector<int> v{1, 2, 3}; auto it = v.begin(); std::cout<<*it++<<*it<<*++it<<*it--<<*--it; return 0; }
