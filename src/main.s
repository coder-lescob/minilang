.global _start
.global exit

.section .text
_start:
  mov %rsp, %rax
  call display_args
exit:
  ; exit the program with code 0
  mov $0x3c, %rax
  mov $0, %rdi
  syscall

.section .data
nl: .ascii "\n"
