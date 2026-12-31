#import "UI/Screen.h"
int main(int argc, const char *argv[]) { @autoreleasepool {
    NSError *e; World *none = [[World alloc] initWithRows:@[ @"###", @"##" ] seed:1 error:&e]; printf("%d %ld %s\n", none == nil, (long)e.code, e.localizedDescription.UTF8String);
    NSArray *rows = @[ @"############", @"#@..#...b..#", @"#...#......#", @"#.!...##...#", @"#####.#g...#", @"#..~~.#....#", @"#..~~......#", @"############" ];
    World *w = [[World alloc] initWithRows:rows seed:2026 error:NULL]; w.hero.orders = [@[ @">2,3", @">8,2", @"wait" ] mutableCopy]; __block int lines = 0; w.listener = ^(NSString *l) { lines++; printf("%s\n", l.UTF8String); };
    printf("%s\n", [Screen draw:w].UTF8String); while ([w tick] && w.turn < 7) if (w.turn % 5 == 0) printf("-- %s\n", w.score.UTF8String); printf("%s\n%s %d %s\n", [Screen draw:w].UTF8String, w.score.UTF8String, lines, w.hero.bag.description.UTF8String); w.listener = nil; }
    printf("end\n"); return 0; }
