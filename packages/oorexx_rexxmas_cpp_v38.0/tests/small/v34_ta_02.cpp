 typedef struct {int a,b;} P; typedef struct Q_{int x;} Q,*QP; typedef union{int i;float f;} UU; typedef enum {RED,BLUE} Col;
int main(){ P p={1,2}; std::cout<<p.a+p.b; Q q; q.x=1; std::cout<<q.x; return 0; }
