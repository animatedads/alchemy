struct P{char c;int a[3];int x,y;};int main(){struct P p;p.a[1]=7;p.x=2;p.y=1;return p.a[1]+p.x+p.y+sizeof(struct P);}
