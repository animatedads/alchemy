 
int main(){ int a = 7; int* p = &a; int** pp = &p; **pp = 8; std::cout<<a<<*&a<<(&*p == p)<<p[0]<<0[p]<<*(p + 0)<<(&a)[0]; int arr[4] = {1,2,3,4}; int* e = arr + 4; std::cout<<(e - arr)<<*--e<<e[-1]<<*(arr + 1)<<(arr < e)<<(&arr[1] == arr + 1)<<1[arr]; return 0; }
