struct N{ std::array<std::unique_ptr<N>,2> kids{}; int x=1; };
int main(){ N r; N* n=&r; for(int i:{1,0,1}){ auto& k=n->kids[i]; if(!k) k=std::make_unique<N>(); n=k.get(); ++n->x; } std::cout<<r.kids[1]->kids[0]->kids[1]->x<<r.kids[1]->x; return 0; }
