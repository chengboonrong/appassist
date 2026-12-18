#include <Hypervisor/Hypervisor.h>
#include <stdio.h>
int main(){ hv_return_t r = hv_vm_create(NULL); printf("hv_vm_create=%d (0=ok)\n", r); if(!r) hv_vm_destroy(); return 0; }
