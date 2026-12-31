 #include <iostream>
int main(){ int x = 10; int* p = &x; int** pp = &p; int& r = x; const int* cp = &x; int* const pc = &x; **pp = 20; r += 1; *pc += 1; std::cout << x << *cp << (p == &r) << (*pp == pc); int arr[5] = {1,2,3,4,5}; int* q = arr + 1; std::cout << *q++ << *++q << q[-1] << (q - arr) << *(arr + 4) << (&arr[4] - &arr[1]) << sizeof(arr) / sizeof(*arr) << '\n'; return 0; }
