 
int main(){ std::deque<int> d{1,2,3}; d.push_front(0); d.pop_back(); d[1]=7; for(auto it=d.rbegin();it!=d.rend();++it) std::cout<<*it; std::stack<int> s; s.push(1); s.push(2); std::cout<<s.top()<<s.size(); std::queue<int> q; q.push(1); q.push(2); q.pop(); std::cout<<q.front()<<q.back(); return 0; }
