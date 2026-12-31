int main(){ const char* p = "12ab"; char* e; long v = std::strtol(p, &e, 10); std::cout << v << *e << (e - p); return 0; }
