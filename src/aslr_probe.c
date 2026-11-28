#include <inttypes.h>
#include <stdio.h>
#include <unistd.h>

int main(void)
{
    int local = 0;

    /* GCC on the target Linux ABI supports printing the code address this way. */
    printf("%ld 0x%" PRIxPTR " 0x%" PRIxPTR "\n",
           (long)getpid(), (uintptr_t)&local, (uintptr_t)&main);
    return 0;
}
