 int twice(int x){ return 2 * x; }
int main(){ typedef int I; typedef I* IP; typedef int A3[3]; typedef int (*FP)(int); using D = double; using V = std::vector<int>; using F = int(int); I a = 1; IP p = &a; A3 arr = {1,2,3}; FP fp = twice; F* f2 = twice; V v{1}; D d = 2.5; std::cout<<*p<<arr[2]<<fp(2)<<f2(3)<<v.size()<<d; return 0; }
