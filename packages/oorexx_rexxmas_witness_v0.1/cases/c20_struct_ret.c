struct P{int x;int y;};struct P mk(int a){struct P p;p.x=a;p.y=a*2;return p;}int main(){struct P q=mk(4);struct P r;r=q;r.x=1;return q.x*10+r.y+mk(3).y;}
