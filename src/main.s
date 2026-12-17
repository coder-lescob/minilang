.global _start

.section .text
_start:
  mov $1, %rax
  mov $1, %rdi
  lea msg(%rip), %rsi
  mov $msglen, %rdx
  syscall

  ; exit the program with code 0
  mov $0x3c, %rax
  mov $0, %rdi
  syscall

.section .rodata
msg: .ascii "Hello, world !\n"
msglen = . - msg
