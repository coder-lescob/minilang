.global display_args
.section .text
display_args:
  mov %rax, %r9 ; rsp
  xor %r8, %r8

arg_loop:
  cmpq 0(%r9), %r8
  je end_arg_loop
  mov $1, %rax ; sys_write
  mov $1, %rdi ; stdout
  mov 8(%r9,%r8,8), %rsi ; first arg
  xor %rdx, %rdx
arg_len:
  cmpb $0, 0(%rsi,%rdx,1)
  je display_arg
  inc %rdx
  jmp arg_len
display_arg:
  syscall
  
  ; write new line
  mov $1, %rax
  mov $1, %rdi
  lea nl(%rip), %rsi ; new line
  mov $1, %rdx
  syscall

  inc %r8
  jmp arg_loop
end_arg_loop:
  ret

.section .data
nl: .ascii "\n"
