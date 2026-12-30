 
int main(){ int a = 1; a += 2; a -= 1; a *= 5; a /= 3; a %= 2; a <<= 4; a >>= 1; a |= 3; a &= 6; a ^= 15; std::cout<<a; double d = 1; d += 0.5; d *= 3; d /= 2; d -= 0.25; std::cout<<d; std::string s = "a"; s += 'b'; s += "c"; s += s; std::cout<<s; int* p = &a; int arr[3]{}; p = arr; p += 2; p -= 1; std::cout<<(p - arr); bool f = true; f &= false; f |= true; f ^= true; std::cout<<f; return 0; }
