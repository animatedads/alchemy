 
int main(){ signed char a = -1; unsigned char b = a; char c = 'A'; unsigned short us = 65535; us++; short s = -32768; unsigned u = -1; long long ll = -1; unsigned long long ull = ll; std::cout<<int(a)<<int(b)<<c<<us<<s<<u<<ull<<(char)66<<std::is_signed_v<char>; return 0; }
