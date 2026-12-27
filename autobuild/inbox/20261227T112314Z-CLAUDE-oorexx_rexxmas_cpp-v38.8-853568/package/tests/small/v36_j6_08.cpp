 
int main(){ std::list<int> l{3,1,2}; l.sort(); l.push_front(0); l.reverse(); for(int x:l) std::cout<<x; auto it=std::next(l.begin()); l.insert(it,9); l.erase(it); l.remove(0); l.unique(); std::list<int> m{5}; l.splice(l.end(),m); l.merge(m); for(int x:l) std::cout<<x; std::cout<<m.size(); return 0; }
