.ifndef LEXER
LEXER = 1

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
  # set token type to invalid and set the valbuf to 0
  movw $TOKEN_INVALID, token_type(%rip)
  movq $0, valbuf(%rip)
  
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
  # blank chars
  cmpb $'\n', (%rcx)
  je emit_eol
  cmpb $' ', (%rcx)
  je skip_char
  
  # operators
  cmpb $'+', (%rcx)
  je next_op
  cmpb $'-', (%rcx)
  je next_op
  cmpb $'*', (%rcx)
  je next_op
  cmpb $'/', (%rcx)
  je next_op
  cmpb $'%', (%rcx)
  je next_op
  cmpb $'&', (%rcx)
  je next_op
  cmpb $'|', (%rcx)
  je next_op
  cmpb $':', (%rcx)
  je next_op
  cmpb $'@', (%rcx)
  je next_op
  cmpb $'=', (%rcx)
  je next_op
  cmpb $'(', (%rcx)
  je next_op
  cmpb $')', (%rcx)
  je next_op
  
  # identifier or keyword
  call guess_id_len
  cmp $0, %rax
  je  end
  mov %rax, %rdi

  # move the read_ptr
  addq %rdi, lexer_read_ptr(%rip)
  
  # hash it
  call fnv_1a_hash

  # hash is in %rax
  # compare the hash with all keywords
  xorq %r10, %r10
kw_loop:
  cmpq $numkw, %r10
  je not_kw
  
  # verify the hash
  lea keywords_hashes(%rip), %rcx
  cmpq %rax, (%rcx, %r10, 8)
  jne next_kw

  # keyword match !
  movw $TOKEN_KW_BASE, token_type(%rip)
  mov  %r10, %rdi
  addw %di, token_type(%rip)

  jmp end
next_kw:
  inc %r10
  jmp kw_loop
not_kw:
  
  # not keyword, identifier
  movw $TOKEN_ID, token_type(%rip)
  movq %rax, valbuf(%rip)

  jmp end
next_op:
  movw $TOKEN_OP, token_type(%rip)
  movb (%rcx), %cxl
  movb %cxl, valbuf(%rip)
  incq lexer_read_ptr(%rip)
  jmp end
emit_eof:
  movw $TOKEN_EOF, token_type(%rip)
  jmp end
emit_eol:
  movw $TOKEN_EOL, token_type(%rip)
  incq lexer_read_ptr(%rip)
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

# try to guess the length of the identifier present in a buffer pointed by %rcx
# return value in %rax
guess_id_len:
  xorq %rax, %rax
guess_loop:
  # is end of buffer
  cmpb $0, (%rcx, %rax, 1)
  je end_guess
  
  cmpb $'A', (%rcx, %rax, 1)
  jl  end_guess
  cmpb $'z', (%rcx, %rax, 1)
  ja  end_guess
  cmpb $'a', (%rcx, %rax, 1)
  jl  verify_guess_gap
  
  jmp next_guess
verify_guess_gap:
  cmpb $'Z', (%rcx, %rax, 1)
  ja  end_guess
next_guess:
  inc %rax
  jmp guess_loop
end_guess:
  ret

# hash the string at %rcx with the length in %rdi
# uses FNV-1a hash algorithm (64 bits)
# https://en.wikipedia.org/wiki/Fowler%E2%80%93Noll%E2%80%93Vo_hash_function
FNV_offset_biasis = 0xcbf29ce484222325
FNV_prime         = 0x00000100000001b3
fnv_1a_hash:
  # %rax is the hash
  movq $FNV_offset_biasis, %rax
  xorq %r11, %r11
hash_loop:
  cmpq %rdi, %r11
  jge hash_finish
  
  # xor step
  xorq %rbx, %rbx
  movb (%rcx, %r11, 1), %bxl
  xorq %rbx, %rax
  
  # mul step
  movq $FNV_prime, %rdx
  mulq %rdx

  inc %r11 
  jmp hash_loop
hash_finish:
  ret

.section .bss

lexer_read_ptr: .quad 0

# variables
bufcap = 512
buflen: .quad 0
buf:    .skip bufcap + 1

acc: .quad 0

# -- TOKENS --
TOKEN_INVALID = -1
TOKEN_EOF     = 0 # end of file
TOKEN_NUM     = 1 # number : val;
TOKEN_OP      = 2 # op character : val;
TOKEN_EOL     = 3
TOKEN_ID      = 4 # val == hash;

# -- KEYWORDS --
TOKEN_KW_BASE = 5
TOKEN_ALLOC   = TOKEN_KW_BASE + 0
TOKEN_DROP    = TOKEN_KW_BASE + 1
TOKEN_LOOP    = TOKEN_KW_BASE + 2
TOKEN_IF      = TOKEN_KW_BASE + 3
TOKEN_END     = TOKEN_KW_BASE + 4
TOKEN_BYTE    = TOKEN_KW_BASE + 5
TOKEN_WORD    = TOKEN_KW_BASE + 6
TOKEN_DOUBLE  = TOKEN_KW_BASE + 7
TOKEN_QUAD    = TOKEN_KW_BASE + 8

valcap = 8
sizeof_token = 2 + valcap

curr_token:
token_type: .word 0
valbuf:     .skip valcap

.section .rodata
keywords_hashes:
  .quad 0x69cf93bb73bb6a16 # alloc
  .quad 0xf1a2a766dcd55bac # drop
  .quad 0xcdece4ad70d57deb # loop
  .quad 0x08b73007b55c3e26 # if
  .quad 0xc2f00318f053500a # end
  .quad 0x6828a99c1e3216ff # byte
  .quad 0x7058fcf636683f3d # word
  .quad 0xa0880a9ce131dea8 # double
  .quad 0x1e098107b28689ce # quad
numkw = (. - keywords_hashes) / 8
.endif
