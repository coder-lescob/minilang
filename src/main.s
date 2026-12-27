.global _start # entry point: _start
.include "src/lexer.s"
.include "src/expr.s"
.include "src/genexpr.s"

.section .text
_start:
  movq $0, buflen(%rip)
  xor %rax, %rax
  mov %rax, lexer_read_ptr(%rip)

  call parse_expr
/* loop:
  # read and prints
  call next_token
  cmpw $TOKEN_EOF, token_type(%rip)
  je end_loop

  cmpw $TOKEN_INVALID, token_type(%rip)
  je syntax_error_invalid_token

  # do whatever with token
  mov $1, %rax
  mov $1, %rdi
  lea curr_token(%rip), %rsi
  mov $sizeof_token, %rdx
  syscall

  jmp loop
end_loop: */
  movb $ARITHMETIC_32, arithmetic_kind(%rip)
  call expr_codegen

  # exit the program with code 0
  mov $0x3c, %rax
  mov $0, %rdi
  syscall

/* syntax_error_invalid_token:
  # prints an error message
  mov $1, %rax
  mov $2, %rdi
  lea invalid_tok_msg(%rip), %rsi
  mov $invalid_tok_msg_len, %rdx
  syscall

  lea buf(%rip), %rcx
  mov lexer_read_ptr(%rip), %rax
  lea (%rcx, %rax, 1), %rsi
  
  mov $1, %rax
  mov $2, %rdi
  mov $1, %rdx
  syscall
  
  jmp end_loop */

.section .rodata

invalid_tok_msg: .ascii "Syntax error: Invalid character in token : "
invalid_tok_msg_len = . - invalid_tok_msg
