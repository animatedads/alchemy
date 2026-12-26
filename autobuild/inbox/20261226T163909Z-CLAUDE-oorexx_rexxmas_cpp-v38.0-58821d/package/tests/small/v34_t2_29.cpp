int main(){ union U{float f; unsigned u; unsigned char b[4];}; U x; x.f=-1.5f; std::cout<<x.u<<" "<<(int)x.b[3]<<" "<<(int)x.b[0]; return 0; }
