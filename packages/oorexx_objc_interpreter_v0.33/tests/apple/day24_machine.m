/*
 * vm.m - a small stack machine with an assembler
 */
#import <Foundation/Foundation.h>
#include <stdint.h>
#ifndef __APPLE__
#define CFSwapInt32HostToLittle(x) (x)
#endif
#include <stdarg.h>
#include <string.h>

#define VM_STACK_MAX 64
#define FOREACH_OP(X) X(HALT, 0) X(PUSH, 1) X(ADD, 0) X(SUB, 0) X(MUL, 0) X(DIV, 0) X(DUP, 0) X(SWAP, 0) X(JMP, 1) X(JZ, 1) X(LOAD, 1) X(STORE, 1) X(PRINT, 0) X(CALL, 1) X(RET, 0) X(LT, 0)

typedef enum {
#define X(name, n) OP_##name,
    FOREACH_OP(X)
#undef X
    OP_COUNT
} OpCode;

static const struct { const char *name; uint8_t operands; } kOps[] = {
#define X(name, n) [OP_##name] = { #name, n },
    FOREACH_OP(X)
#undef X
};

typedef struct VM {
    int32_t stack[VM_STACK_MAX], globals[16];
    size_t calls[16];
    int32_t *sp;
    size_t pc, depth;
    unsigned long long ticks;
    union { uint32_t word; struct { uint8_t halted : 1, trace : 1; } bits; } flags;
} VM;

@interface VMError : NSException
@property (nonatomic, readonly) size_t pc;
+ (void)raiseAt:(size_t)pc format:(NSString *)format, ... NS_FORMAT_FUNCTION(2, 3) __attribute__((noreturn));
@end

@implementation VMError
+ (void)raiseAt:(size_t)pc format:(NSString *)format, ... {
    va_list ap;
    va_start(ap, format);
    NSString *reason = [[NSString alloc] initWithFormat:format arguments:ap];
    va_end(ap);
    VMError *e = [[self alloc] initWithName:@"VMError" reason:reason userInfo:@{ @"pc" : @(pc) }];
    @throw e;
}
- (size_t)pc { return [self.userInfo[@"pc"] unsignedLongValue]; }
@end

@interface Assembler : NSObject
+ (NSData *)assemble:(NSString *)source;
+ (NSString *)disassemble:(NSData *)code;
@end

@implementation Assembler
+ (NSData *)assemble:(NSString *)source {
    NSMutableData *code = [NSMutableData data];
    NSMutableDictionary<NSString *, NSNumber *> *labels = [NSMutableDictionary dictionary];
    NSMutableArray<NSDictionary *> *fixups = [NSMutableArray array];
    __block NSUInteger lineNo = 0;
    [source enumerateLinesUsingBlock:^(NSString *line, BOOL *stop) {
        lineNo++;
        NSRange c = [line rangeOfString:@";"];
        if (c.location != NSNotFound) line = [line substringToIndex:c.location];
        line = [line stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        if (!line.length) return;
        if ([line hasSuffix:@":"]) { labels[[line substringToIndex:line.length - 1]] = @(code.length); return; }
        NSArray<NSString *> *parts = [line componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        parts = [parts filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"length > 0"]];
        int op = -1;
        for (int i = 0; i < OP_COUNT; i++) if (strcasecmp(kOps[i].name, parts[0].UTF8String) == 0) { op = i; break; }
        if (op < 0) [VMError raiseAt:code.length format:@"line %lu: unknown op '%@'", (unsigned long)lineNo, parts[0]];
        uint8_t b = (uint8_t)op;
        [code appendBytes:&b length:1];
        if (kOps[op].operands) {
            if (parts.count < 2) [VMError raiseAt:code.length format:@"line %lu: %s needs an operand", (unsigned long)lineNo, kOps[op].name];
            NSScanner *s = [NSScanner scannerWithString:parts[1]];
            int v = 0;
            if (![s scanInt:&v]) [fixups addObject:@{ @"at" : @(code.length), @"label" : parts[1] }];
            int32_t le = (int32_t)CFSwapInt32HostToLittle((uint32_t)v);
            [code appendBytes:&le length:sizeof(le)];
        }
    }];
    for (NSDictionary *f in fixups) {
        NSNumber *target = labels[f[@"label"]];
        if (!target) [VMError raiseAt:[f[@"at"] unsignedLongValue] format:@"undefined label %@", f[@"label"]];
        uint32_t t = CFSwapInt32HostToLittle(target.unsignedIntValue);
        [code replaceBytesInRange:NSMakeRange([f[@"at"] unsignedIntegerValue], 4) withBytes:&t];
    }
    return [code copy];
}
+ (NSString *)disassemble:(NSData *)code {
    NSMutableString *out = [NSMutableString string];
    const uint8_t *p = code.bytes, *end = p + code.length, *base = p;
    while (p < end) {
        uint8_t op = *p;
        [out appendFormat:@"%04td %s", p - base, kOps[op].name];
        p++;
        if (kOps[op].operands) { int32_t v; memcpy(&v, p, sizeof v); [out appendFormat:@" %d", v]; p += sizeof v; }
        [out appendString:@"\n"];
    }
    return out;
}
@end

static inline void vm_push(VM *vm, int32_t v) {
    if (vm->sp - vm->stack >= VM_STACK_MAX) [VMError raiseAt:vm->pc format:@"stack overflow"];
    *vm->sp++ = v;
}
static inline int32_t vm_pop(VM *vm) {
    if (vm->sp == vm->stack) [VMError raiseAt:vm->pc format:@"stack underflow"];
    return *--vm->sp;
}
static int32_t vm_operand(VM *vm, const uint8_t *code) { int32_t v; memcpy(&v, code + vm->pc, sizeof v); vm->pc += sizeof v; return v; }

static void vm_run(VM *vm, NSData *program, void (^print)(int32_t)) {
    const uint8_t *code = program.bytes;
    vm->sp = vm->stack;
    for (vm->pc = 0; !vm->flags.bits.halted && vm->pc < program.length; vm->ticks++) {
        int32_t a, b;
        OpCode op = (OpCode)code[vm->pc++];
        switch (op) {
#define BINARY(OP, EXPR) case OP_##OP: b = vm_pop(vm); a = vm_pop(vm); vm_push(vm, (EXPR)); break
            BINARY(ADD, a + b);
            BINARY(SUB, a - b);
            BINARY(MUL, a * b);
            BINARY(LT, a < b);
#undef BINARY
            case OP_DIV: b = vm_pop(vm); a = vm_pop(vm); if (b == 0) [VMError raiseAt:vm->pc - 1 format:@"division by zero"]; vm_push(vm, a / b); break;
            case OP_PUSH: vm_push(vm, vm_operand(vm, code)); break;
            case OP_DUP: a = vm_pop(vm); vm_push(vm, a); vm_push(vm, a); break;
            case OP_SWAP: b = vm_pop(vm); a = vm_pop(vm); vm_push(vm, b); vm_push(vm, a); break;
            case OP_JMP: vm->pc = (size_t)vm_operand(vm, code); break;
            case OP_JZ: { int32_t t = vm_operand(vm, code); if (!vm_pop(vm)) vm->pc = (size_t)t; } break;
            case OP_LOAD: vm_push(vm, vm->globals[vm_operand(vm, code) & 15]); break;
            case OP_STORE: a = vm_operand(vm, code); vm->globals[a & 15] = vm_pop(vm); break;
            case OP_CALL: { int32_t t = vm_operand(vm, code); vm->calls[vm->depth++] = vm->pc; vm->pc = (size_t)t; break; }
            case OP_RET: vm->pc = vm->calls[--vm->depth]; break;
            case OP_PRINT: print(vm_pop(vm)); break;
            case OP_HALT: vm->flags.bits.halted = 1; break;
            case OP_COUNT: default: [VMError raiseAt:vm->pc - 1 format:@"bad opcode %d", op];
        }
    }
}

int main(void) {
    @autoreleasepool {
        NSString *factorial = @"  push 6\n  store 0\n  push 1\n  store 1\nloop:\n  load 0\n  jz done ; finished\n  load 1\n  load 0\n  mul\n  store 1\n  load 0\n  push 1\n  sub\n  store 0\n  jmp loop\ndone:\n  load 1\n  print\n  call sub\n  halt\nsub:\n  push 7\n  dup\n  mul\n  print\n  ret\n";
        NSData *code = [Assembler assemble:factorial];
        printf("%lu bytes\n%s", (unsigned long)code.length, [Assembler disassemble:code].UTF8String);
        VM vm = { .flags.word = 0 };
        NSMutableArray<NSNumber *> *output = [NSMutableArray array];
        vm_run(&vm, code, ^(int32_t v) { [output addObject:@(v)]; });
        printf("%s after %llu ticks\n", [output componentsJoinedByString:@" "].UTF8String, vm.ticks);
        for (NSString *bad in @[ @"push 1\npush 0\ndiv", @"add", @"push", @"jmp nowhere", @"frob 1" ]) {
            @try {
                VM m;
                memset(&m, 0, sizeof m);
                vm_run(&m, [Assembler assemble:bad], ^(int32_t v) { });
            } @catch (VMError *e) {
                printf("%s at %zu: %s\n", e.name.UTF8String, e.pc, e.reason.UTF8String);
            } @finally { fflush(stdout); }
        }
        printf("%zu %zu\n", sizeof(kOps) / sizeof(kOps[0]), offsetof(VM, globals));
    }
    return 0;
}
