struct S{int a[2];int b;};int main(){struct S s;s.b=7;s.a[0]=1;s.a[1]=2;int i=2;return s.a[i];}
