#import <Foundation/Foundation.h>
#include <stdbool.h>
#include <errno.h>
#ifndef __APPLE__
#define nullable
#endif
#include <getopt.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
// a word-count command line tool with options and usage, reads files and standard input
typedef struct { unsigned long lines, words, bytes; } Counts;
static struct { bool lines, words, bytes, json; int width; const char *title; } opt = { .width = 7 };
static void usage(FILE *f, const char *me) { fprintf(f, "usage: %s [-lwcj] [-n width] [--title text] [file ...]\n", me); }
static Counts count(FILE *f) { Counts c = { 0 }; int ch, in = 0; while ((ch = getc(f)) != EOF) { c.bytes++; if (ch == '\n') c.lines++; if (strchr(" \t\r\n\v\f", ch)) in = 0; else if (!in) in = 1, c.words++; } return c; }
static int run(int argc, char *argv[]) {
  static const struct option longopts[] = { { "lines", no_argument, NULL, 'l' }, { "words", no_argument, NULL, 'w' }, { "json", no_argument, NULL, 'j' }, { "title", required_argument, NULL, 't' }, { "width", required_argument, 0, 'n' }, { NULL, 0, NULL, 0 } };
  memset(&opt, 0, sizeof opt); opt.width = 7; int ch; optind = 1; opterr = 0;
  while ((ch = getopt_long(argc, argv, "lwcjn:t:", longopts, NULL)) != -1) switch (ch) { case 'l': opt.lines = true; break; case 'w': opt.words = true; break; case 'c': opt.bytes = true; break; case 'j': opt.json = true; break; case 'n': opt.width = atoi(optarg); break; case 't': opt.title = optarg; break; default: usage(stdout, argv[0]); return 64; }
  if (!opt.lines && !opt.words && !opt.bytes) opt.lines = opt.words = opt.bytes = true; argc -= optind; argv += optind; Counts t = { 0 }; NSMutableArray *out = [NSMutableArray new]; int rc = 0;
  if (opt.title) printf("== %s\n", opt.title);
  for (int i = 0; i < argc; i++) { FILE *f = fopen(argv[i], "r"); if (!f) { printf("%s: %s\n", argv[i], strerror(errno)); rc = 1; continue; } Counts c = count(f); fclose(f); t.lines += c.lines; t.words += c.words; t.bytes += c.bytes; if (opt.json) [out addObject:@{ @"file" : @(argv[i]), @"lines" : @(c.lines), @"words" : @(c.words), @"bytes" : @(c.bytes) }]; else { if (opt.lines) printf("%*lu", opt.width, c.lines); if (opt.words) printf("%*lu", opt.width, c.words); if (opt.bytes) printf("%*lu", opt.width, c.bytes); printf(" %s\n", argv[i]); } }
  if (opt.json) { NSData *d = [NSJSONSerialization dataWithJSONObject:out options:NSJSONWritingSortedKeys error:nil]; fwrite(d.bytes, 1, d.length, stdout); putchar('\n'); } else if (argc > 1) printf("%*lu total\n", opt.width, t.words); return rc; }
int main(void) { @autoreleasepool { [@"one two\nthree\n" writeToFile:@"/tmp/w1.txt" atomically:YES encoding:NSUTF8StringEncoding error:NULL]; [@"x" writeToFile:@"/tmp/w2.txt" atomically:YES encoding:NSUTF8StringEncoding error:NULL];
  char *a1[] = { "wc", "/tmp/w1.txt", "/tmp/w2.txt", NULL }, *a2[] = { "wc", "-lw", "-n5", "/tmp/w1.txt", NULL }, *a3[] = { "wc", "--json", "--title=Hi there", "/tmp/w2.txt", NULL }, *a4[] = { "wc", "-x", NULL }, *a5[] = { "wc", "--width", "3", "-c", "--", "/tmp/w2.txt", "/tmp/none", NULL };
  printf("-> %d\n", run(3, a1)); printf("-> %d\n", run(4, a2)); printf("-> %d\n", run(4, a3)); printf("-> %d\n", run(2, a4)); printf("-> %d\n", run(7, a5)); remove("/tmp/w1.txt"); remove("/tmp/w2.txt"); } return 0; }
