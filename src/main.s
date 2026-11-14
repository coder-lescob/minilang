.global _start

.section .text
_start:
  ; write msg to stdout 
  mov $1, %rax ; syscall num
  mov $1, %rdi ; stdout
  lea msg(%rip), %rsi ; msg buffer
  mov $msg_len, %rdx  ; the length of the buffer
  syscall
  
  ; exit the program with code 0
  mov $0x3c, %rax
  mov $0, %rdi
  syscall

.section .data
msg: .ascii "Hello, world!\n"
msg_len = . - msg
