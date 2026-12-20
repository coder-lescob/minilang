.section .text
read_buf:
  # read stdin
  mov $0, %rax
  mov $0, %rdi
  lea buf(%rip), %rsi
  mov $bufcap, %rdx
  syscall
  
  # get the returned length in buflen
  mov %rax, buflen(%rip)

  # apply the null terminator
  movb $0, (buf + bufcap)(%rip)
  ret

print_buf:
  # print to stdout
  mov $1, %rax
  mov $1, %rdi
  lea buf   (%rip), %rsi
  mov buflen(%rip), %rdx
  syscall
  ret

# input %rax, current index
# output %rax, next index
next_token:
  # set token type to invalid
  movw $TOKEN_INVALID, token_type(%rip)
  
  # if buflen > idx : do not fetch
  mov lexer_read_ptr(%rip), %rax
  cmpq %rax, buflen(%rip)
  ja no_fetch1

  # fetch a new block
  call read_buf
  xor %rax, %rax
  mov %rax, lexer_read_ptr(%rip)
  
  # block fetched had size 0 thus we cannot fetch anymore
  # signal that with en eof token 
  cmpq $0, buflen(%rip)
  je emit_eof
no_fetch1:
  lea buf(%rip), %rcx
  mov lexer_read_ptr(%rip), %rax
  lea (%rcx, %rax, 1), %rcx

  # if '0' <= char <= '9' then number
  cmpb $'0', (%rcx)
  jl not_num
  cmpb $'9', (%rcx)
  ja not_num

  # number, ret val next index
  call next_num
  
  # write the token
  movw $TOKEN_NUM, token_type(%rip)
  movq acc(%rip), %rcx
  movq %rcx, valbuf(%rip)

  # move the read pointer
  mov %rax, lexer_read_ptr(%rip)

  jmp end
not_num:
  cmpb $'\n', (%rcx)
  je skip_char
  cmpb $' ', (%rcx)
  je skip_char

  cmpb $'+', (%rcx)
  je next_op
  cmpb $'-', (%rcx)
  je next_op
  cmpb $'*', (%rcx)
  je next_op
  cmpb $'/', (%rcx)
  je next_op
  
  xor %r11, %r11
keywords_loop:
  cmpq $numkw, %r11
  jae  not_kw

  # current token is keyword ?
  call kwcmp
  
  lea keywords_len(%rip), %r10
  mov (%r10, %r11, 8), %r10
  inc %r11
  cmp %r10, %rax
  jne keywords_loop
  
  # loads the index in rcx
  dec %r11
  mov %r11, %rcx
  and $0xFFFF, %rcx
  
  # write the token
  movw $TOKEN_KW_BASE, token_type(%rip)
  addw %cx, token_type(%rip) 
  
  # skip the word in the buffer
  addq %rax, lexer_read_ptr(%rip)

  jmp end
not_kw:
  jmp end
next_op:
  movw $TOKEN_OP, token_type(%rip)
  movb (%rcx, %rax, 1), %cxl
  movb %cxl, valbuf(%rip)
  incq lexer_read_ptr(%rip)
  jmp end
emit_eof:
  movw $TOKEN_EOF, token_type(%rip)
  jmp end
skip_char:
  incq lexer_read_ptr(%rip)
  jmp next_token
end:
  ret

# input val: initial index
# ret val  : final index
next_num:
  movq $0, acc(%rip)
num_loop:
  cmpq %rax, buflen(%rip)
  ja no_fetch2
  
  # fetch a new block
  call read_buf
  xor %rax, %rax
no_fetch2:
  
  lea buf(%rip), %rcx
  cmpb $'0', (%rcx, %rax, 1)
  jl out_num
  cmpb $'9', (%rcx, %rax, 1)
  ja out_num
  
  # classic algo:
  # acc = 10 * acc + buf[idx] - '0';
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

# compares the string pointed by %rcx with the %r11th keyword
# returns the length until it differs in %rax
kwcmp:
  xor %rax, %rax
  lea keywords(%rip), %rbx
  lea (%rbx, %r11, 8), %rbx
cmploop:
  # do I reach the null terminator of any ?
  cmpb $0, (%rcx, %rax, 1)
  je endcmp
  cmpb $0, (%rbx, %rax, 1)
  je endcmp
  
  # if buf[%rax] != other[%rax]
  movb (%rbx, %rax, 1), %dxl
  cmpb %dxl, (%rcx, %rax, 1)
  jne endcmp

  inc %rax
  jmp cmploop
endcmp:
  ret
  
.section .bss

lexer_read_ptr: .quad 0

# variables
bufcap = 512
buflen: .quad 0
buf:    .skip bufcap + 1

acc: .quad 0

TOKEN_INVALID = -1
TOKEN_EOF     = 0 # end of file
TOKEN_NUM     = 1 # number : val;
TOKEN_OP      = 2 # op character : val;
TOKEN_KW_BASE = 3

valcap = 512
sizeof_token = 2 + valcap

curr_token:
token_type: .word 0
valbuf:     .skip valcap

.section .rodata
keywords:
  .ascii "alloc\0\0\0"
  .ascii "drop\0\0\0\0"
  .ascii "loop\0\0\0\0"
  .ascii "if\0\0\0\0\0\0"
  .ascii "end\0\0\0\0\0"
  .ascii "byte\0\0\0\0"
  .ascii "word\0\0\0\0"
  .ascii "double\0"
  .ascii "quad\0\0\0\0"
numkw = (. - keywords) / 8
keywords_len:
  .quad 5
  .quad 4
  .quad 4
  .quad 2
  .quad 3
  .quad 4
  .quad 4
  .quad 7
  .quad 4
