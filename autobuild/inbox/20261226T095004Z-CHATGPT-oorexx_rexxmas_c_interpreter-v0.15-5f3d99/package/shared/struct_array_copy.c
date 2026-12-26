struct P{int a[2];};int main(){struct P p,q;p.a[0]=3;p.a[1]=4;q=p;q.a[0]=9;return p.a[0]*10+q.a[0];}
