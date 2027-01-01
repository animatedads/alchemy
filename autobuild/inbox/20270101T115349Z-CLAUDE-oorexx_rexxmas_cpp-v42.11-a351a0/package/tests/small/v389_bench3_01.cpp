 using namespace std; void show(const list<int>& l){ for (int x : l) cout<<x; cout<<' '; }
int main(){ list<int> l{3,1,2}; show(l); l.sort(greater<>()); show(l); list<int> m{9,8}; l.splice(l.begin(), m); show(l); l.remove_if([](int x){ return x > 8; }); show(l); cout<<m.size(); return 0; }
