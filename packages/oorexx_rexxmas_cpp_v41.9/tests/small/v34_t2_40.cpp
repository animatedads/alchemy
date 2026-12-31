int main(){ char b[8]="hi"; std::sprintf(b+2,"%d",42); std::puts(b); printf("%s|%5.2f|%-4d|\n",b,2.345,7); return 0; }
