.ifndef GENEXPR
GENEXPR = 1
.section .text

# generate machine code to evaluate the RPN notation, 
# result targets %rax for now
expr_codegen:
  call reset_pool
  
  xorq %rax, %rax
  movq $ARITHMETIC_32, arithmetic_kind(%rip)
loop:
  cmpq $20, %rax
  je end_loop
  
  pushq %rax
  call display_mem
  popq %rax

  incq %rax
  jmp loop
end_loop:

  ret

alloc_to_pool:
  movq mem_pool(%rip), %rax
  incq mem_pool(%rip)
  ret

reset_pool:
  movq $0, mem_pool(%rip)
  ret

display_mem:
  cmpq $0, %rax
  jl invalid_mem

  cmpb $ARITHMETIC_8, arithmetic_kind(%rip)
  jne display_mem_not_byte

  cmpq $NUM_REG8, %rax
  jl   display_reg8
  
  subq $NUM_REG8, %rax
  negq %rax
  call print_offset_ahead_rsp

  ret
display_reg8:

  call print_reg8
  ret
display_mem_not_byte:
  
  cmpq $NUM_REG, %rax
  jl   display_reg
  
  subq $NUM_REG, %rax
  movb arithmetic_kind(%rip), %cl
  salq %cl, %rax
  negq %rax
  call print_offset_ahead_rsp

  ret
display_reg:
  
  cmpb $ARITHMETIC_16, arithmetic_kind(%rip)
  jne not_arith16
  
  call print_reg16

  ret
not_arith16:
  cmpb $ARITHMETIC_32, arithmetic_kind(%rip)
  jne not_arith32
  
  call print_reg32

  ret
not_arith32:
  cmpb $ARITHMETIC_64, arithmetic_kind(%rip)
  jne unknown_arithm

  call print_reg64

  ret
unknown_arithm:
  int3 # unknown arithmetic kind
  ret
invalid_mem:
  int3 # invalid memory from the pool
  ret

print_reg64:
  leaq registers64(%rip), %rsi
  leaq (%rsi, %rax, 8), %rsi
  movq $1, %rax
  movq $1, %rdi
  movq $REGISTER_STRLEN, %rdx
  syscall
  ret

print_reg32:
  leaq registers32(%rip), %rsi
  leaq (%rsi, %rax, 8), %rsi
  movq $1, %rax
  movq $1, %rdi
  movq $REGISTER_STRLEN, %rdx
  syscall
  ret

print_reg16:
  leaq registers16(%rip), %rsi
  leaq (%rsi, %rax, 8), %rsi
  movq $1, %rax
  movq $1, %rdi
  movq $REGISTER_STRLEN, %rdx
  syscall
  ret

print_reg8:
  leaq registers8(%rip), %rsi
  leaq (%rsi, %rax, 8), %rsi
  movq $1, %rax
  movq $1, %rdi
  movq $REGISTER_STRLEN, %rdx
  syscall
  ret

# amount ahead in %rsp
print_offset_ahead_rsp:
  # print offset as hexadecimal
  call print_hex

  # prints the suffix
  movq $1, %rax
  movq $1, %rsi
  leaq stack_ptr_relative_suffix(%rip), %rsi
  movq $6, %rdx
  syscall

  ret

print_hex:
  # save the number in the stack
  push %rax

  # write prefix
  mov $1, %rax
  mov $1, %rdi
  lea hex_prefix(%rip), %rsi
  mov $2, %rdx
  syscall
  
  # r10 is the index of the highest 4 bit value
  movq $60, %r10
hexloop:
  cmpq $0, %r10
  jl end_hexloop
  
  movq (%rsp), %r11

  # shift amount by the amount needed
  movq %r10, %rcx
  sarq %cl, %r11
  andq $0x0F, %r11
  
  # move the shift amount to ram
  leaq hexmap(%rip), %rcx
  movb (%rcx, %r11, 1), %cl
  movb %cl, hex_char(%rip)

  # write it out
  mov $1, %rax
  mov $1, %rdi
  lea hex_char(%rip), %rsi
  mov $1, %rdx
  syscall

  subq $4, %r10
  jmp hexloop
end_hexloop:
  pop %rax
  ret

.section .bss

mem_pool:        .quad 0
arithmetic_kind: .byte 0

hex_char: .byte 0

.section .rodata

hex_prefix: .ascii "0x"

ARITHMETIC_8  = 0
ARITHMETIC_16 = 1
ARITHMETIC_32 = 2
ARITHMETIC_64 = 3

REGISTER_STRLEN = 8

registers64:
  .ascii "%rax    "
  .ascii "%rbx    "
  .ascii "%rcx    "
  .ascii "%rdx    "
  .ascii "%rsi    "
  .ascii "%rdi    "
  .ascii "%r8     "
  .ascii "%r9     "
  .ascii "%r10    "
  .ascii "%r11    "

NUM_REG = (. - registers64) / REGISTER_STRLEN

registers32:
  .ascii "%eax    "
  .ascii "%ebx    "
  .ascii "%ecx    "
  .ascii "%edx    "
  .ascii "%esi    "
  .ascii "%edi    "
  .ascii "%r8d    "
  .ascii "%r9d    "
  .ascii "%r10d   "
  .ascii "%r11d   "

registers16:
  .ascii "%ax     "
  .ascii "%bx     "
  .ascii "%cx     "
  .ascii "%dx     "
  .ascii "%si     "
  .ascii "%di     "
  .ascii "%r8w    "
  .ascii "%r9w    "
  .ascii "%r10w   "
  .ascii "%r11w   "

registers8:
  .ascii "%ah     "
  .ascii "%al     "
  .ascii "%bh     "
  .ascii "%bl     "
  .ascii "%ch     "
  .ascii "%cl     "
  .ascii "%dh     "
  .ascii "%dl     "
  .ascii "%sil    "
  .ascii "%dil    "
  .ascii "%r8b    "
  .ascii "%r9b    "
  .ascii "%r10b   "
  .ascii "%r11b   "

NUM_REG8 = (. - registers8) / REGISTER_STRLEN

stack_ptr_relative_suffix:
  .ascii "(%rsp)"

hexmap: .ascii "0123456789ABCDEF"

.endif
