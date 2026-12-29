 
int main(){ int a = 5; int& r = a; int* p = &r; int*& rp = p; *rp = 6; const int& cr = a; int&& rr = std::move(a); rr = 7; std::cout<<a<<*p<<cr; int arr[2] = {1, 2}; int (&ar)[2] = arr; int*& first = p; first = arr; std::cout<<*p<<ar[1]; int& bad = *new int(3); std::cout<<bad; delete &bad; std::cout<<a<<arr[0]; return 0; }
