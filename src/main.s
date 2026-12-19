.global _start

.section .text
_start:
  movq $0, buflen(%rip)
  xor %rax, %rax
loop:
  ; read and prints
  call next_token
  cmpw $TOKEN_EOF, token_type(%rip)
  je end_loop

  cmpw $TOKEN_INVALID, token_type(%rip)
  je syntax_error_invalid_token

  ; do whatever with token
  push %rax
  
  mov $1, %rax
  mov $1, %rdi
  lea token_type(%rip), %rsi
  mov $10, %rdx
  syscall

  pop %rax

  jmp loop
end_loop:
  ; exit the program with code 0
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

read_buf:
  ; read stdin
  mov $0, %rax
  mov $0, %rdi
  lea buf(%rip), %rsi
  mov $bufcap, %rdx
  syscall
  
  ; get the returned length in buflen
  mov %rax, buflen(%rip)
  ret

print_buf:
  ; print to stdout
  mov $1, %rax
  mov $1, %rdi
  lea buf   (%rip), %rsi
  mov buflen(%rip), %rdx
  syscall
  ret

; input %rax, current index
; output %rax, next index
next_token:
  movw $TOKEN_INVALID, token_type(%rip)
  cmpq %rax, buflen(%rip)
  ja no_fetch1 ; buflen > idx

  ; fetch a new block
  call read_buf
  xor %rax, %rax

  cmpq $0, buflen(%rip)
  je emit_eof
no_fetch1:
  
  ; if '0' <= char <= '9' then number
  lea buf(%rip), %rcx
  cmpb $'0', (%rcx, %rax, 1)
  jl not_num
  cmpb $'9', (%rcx, %rax, 1)
  ja not_num

  ; number, ret val next index
  call next_num
  
  ; write the token
  movw $TOKEN_NUM, token_type(%rip)
  movq acc(%rip), %rcx
  movq %rcx, valbuf(%rip)

  jmp end
not_num:
  lea buf(%rip), %rcx
  cmpb $'\n', (%rcx, %rax, 1)
  je skip_char
  cmpb $' ', (%rcx, %rax, 1)
  je skip_char

  cmpb $'+', (%rcx, %rax, 1)
  je next_op
  cmpb $'-', (%rcx, %rax, 1)
  je next_op
  cmpb $'*', (%rcx, %rax, 1)
  je next_op
  cmpb $'/', (%rcx, %rax, 1)
  je next_op

  jmp end
next_op:
  movw $TOKEN_OP, token_type(%rip)
  movb (%rcx, %rax, 1), %cxl
  movb %cxl, valbuf(%rip)
  inc %rax
  jmp end
emit_eof:
  movw $TOKEN_EOF, token_type(%rip)
  jmp end
skip_char:
  inc %rax
  jmp next_token
end:
  ret

; input val: current index
; ret val: next index
next_num:
  movq $0, acc(%rip)
num_loop:
  cmpq %rax, buflen(%rip)
  ja no_fetch2
  
  ; fetch a new block
  call read_buf
  xor %rax, %rax
no_fetch2:
  
  lea buf(%rip), %rcx
  cmpb $'0', (%rcx, %rax, 1)
  jl out_num
  cmpb $'9', (%rcx, %rax, 1)
  ja out_num
  
  ; classic algo:
  ; acc = 10 * acc + buf[idx] - '0';
  mov acc(%rip), %rcx
  shlq $1, %rcx
  shlq $3, acc(%rip)
  add %rcx, acc(%rip)
  leaq buf(%rip), %rcx
  xor %rbx, %rbx
  movb (%rcx, %rax, 1), %bxl
  sub $'0', %rbx
  add %rbx, acc(%rip)

  inc %rax
  jmp num_loop
out_num: 
  ret
  
.section .bss

; variables
bufcap = 512
buflen: .quad 0
buf:    .skip bufcap

acc: .quad 0

TOKEN_INVALID = -1
TOKEN_EOF     = 0 ; end of file
TOKEN_NUM     = 1 ; number : val;
TOKEN_OP      = 2 ; op character : val;

valcap = 512
sizeof_token = 2 + valcap

curr_token:
token_type: .word 0
valbuf:     .skip valcap

.section .rodata

invalid_tok_msg: .ascii "Syntax error: Invalid character at start of token : "
invalid_tok_msg_len = . - invalid_tok_msg
