.global _start # entry point: _start
.include "src/lexer.s"

.section .text
_start:
  movq $0, buflen(%rip)
  xor %rax, %rax
loop:
  # read and prints
  call next_token
  cmpw $TOKEN_EOF, token_type(%rip)
  je end_loop

  cmpw $TOKEN_INVALID, token_type(%rip)
  je syntax_error_invalid_token

  # do whatever with token
  push %rax
  
  mov $1, %rax
  mov $1, %rdi
  lea token_type(%rip), %rsi
  mov $10, %rdx
  syscall

  pop %rax

  jmp loop
end_loop:
  # exit the program with code 0
  mov $0x3c, %rax
  mov $0, %rdi
  syscall

syntax_error_invalid_token:
  push %rax
  
  lea buf(%rip), %rcx
  lea (%rcx, %rax, 1), %rcx
  push %rcx

  mov $1, %rax
  mov $2, %rdi
  lea invalid_tok_msg(%rip), %rsi
  mov $invalid_tok_msg_len, %rdx
  syscall
  
  mov $1, %rax
  mov $2, %rdi
  pop %rcx
  mov %rcx, %rsi
  mov $1, %rdx
  syscall
  
  pop %rax
  jmp end_loop

.section .rodata

invalid_tok_msg: .ascii "Syntax error: Invalid character at start of token : "
invalid_tok_msg_len = . - invalid_tok_msg
