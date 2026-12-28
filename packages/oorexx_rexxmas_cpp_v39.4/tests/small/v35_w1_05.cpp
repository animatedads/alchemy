int main(){ auto cmp=[](int a,int b){ return a>b; }; std::priority_queue<int,std::vector<int>,decltype(cmp)> q(cmp); q.push(3); q.push(1); std::cout<<q.top(); return 0; }
