int main(){ auto u = std::make_unique<int[]>(3); u[1] = 4; int* p = u.get(); p[2] = 6; std::cout << u[1] << u[2]; return 0; }
