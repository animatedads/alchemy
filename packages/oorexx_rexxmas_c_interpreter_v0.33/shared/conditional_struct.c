struct S{int x;};int main(){struct S a,b;a.x=4;b.x=9;return (1?a:b).x;}
