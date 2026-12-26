 struct N{ int w; }; using P=std::shared_ptr<N>;
int main(){ auto cmp=[](const P& a,const P& b){ return a->w>b->w; }; std::priority_queue<P,std::vector<P>,decltype(cmp)> q(cmp); q.push(std::make_shared<N>(N{3})); q.push(std::make_shared<N>(N{1})); std::cout<<q.top()->w; P a=q.top(); q.pop(); std::cout<<a.use_count()<<q.top()->w; return 0; }
