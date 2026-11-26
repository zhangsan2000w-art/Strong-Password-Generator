#include <stdlib.h>
#include "moonbit_runtime.h"

// Generated foreign libraries initialize the allocator through this hook.
// Embedded consumers have no command-line arguments or host env.c adapter.
void moonbit_runtime_init(int argc, char **argv)
{
    (void)argc;
    (void)argv;
    moonbit_allocator_init();
}

// MoonBit core 的 panic/abort 路径引用 moonbit_println（宿主运行时由 env.c 提供，
// 内嵌构建的 vendored runtime 不带它）。设备上没有控制台输出，且 abort 只在
// 不可恢复的 bug 路径触发、随后 moonbit_panic() 会终止程序，这里保持空实现。
void moonbit_println(void *str)
{
    (void)str;
}

void moonbit_eprintln(void *str)
{
    (void)str;
}

_Noreturn void moonbit_panic(void)
{
    abort();
}
