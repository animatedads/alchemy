#include "guest.hpp"
#include <cstdio>
int main(){auto r=umi_mail::guest_selftest(1000);if(r){std::fprintf(stderr,"guest selftest failed %u\n",r);return 1;}std::puts("PASS 1000 guest LOAD/RUN fixture suites, malformed/refused/stale, output bounds, Rexx error encoding, 1 MiB bulk round trip");}
