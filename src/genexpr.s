.ifndef GENEXPR
GENEXPR = 1

.include "src/instructions.s"
.include "src/lexer.s"
.include "src/expr.s"

.section .text

# generate machine code to evaluate the RPN notation, 
# result targets %rax for now
# algorithm:
# Consume next token
# - if it is a number followed by a number or nothing:
#    allocate memory from the pool and move there the number
# - if it is a number followed by an operator:
#    consume the operator
#    do the operation on the last allocated memory from the pool
# - if it is an operator:
#    do the operation on the two last allocated memory from the pool (OLDEST = OLDEST <op> NEWEST)
#    deallocate the one that does not store the result from the pool (deallocated NEWEST)
expr_codegen:
  # the pool is represented as a single number: the number of allocated registers 
  # because that's all that's needed, you can allocate a register by just incrementing it.
  call reset_pool
  

  movb $ARITHMETIC_32, arithmetic_kind(%rip)
  leaq out_stack(%rip), %r10
expr_codegen_loop:
  cmpq %r10, out_stack_ptr(%rip)
  je end_expr_codegen_loop

  pushq %r10
  cmpw $TOKEN_NUM, (%r10)
  jne codegen_maybe_op

  cmpw $TOKEN_NUM, sizeof_token(%r10)
  jne .L0
  
  # allocate to the pool
  call alloc_to_pool
  
  # emits a move num.
  movq 2(%r10), %rdi
  call instruction_move_num
  
  jmp continue_expr_codegen_loop
.L0:
  cmpw $TOKEN_OP, sizeof_token(%r10)
  jne end_expr_codegen_loop

  # emits an op with num
  call get_last_allocated
  movq 2(%r10), %rdi
  movb (sizeof_token + 2)(%r10), %dl
  call instruction_op_num

  # consume operator
  addq $sizeof_token, (%rsp)
  
  jmp continue_expr_codegen_loop
codegen_maybe_op:
  cmpw $TOKEN_OP, (%r10)
  jne end_expr_codegen_loop

  # OLDEST = OLDEST <op> NEWEST; deallocate NEWEST
  call dealloc_from_pool
  movq %rax, %rdi
  call get_last_allocated
  movb 2(%r10), %dl
  call emit_op_reg_reg

continue_expr_codegen_loop:
  popq %r10
  addq $sizeof_token, %r10
  jmp expr_codegen_loop
end_expr_codegen_loop:

  ret

alloc_to_pool:
  movq mem_pool(%rip), %rax
  incq mem_pool(%rip)
  ret

dealloc_from_pool:
  decq mem_pool(%rip)
  movq mem_pool(%rip), %rax
  ret

get_last_allocated:
  movq mem_pool(%rip), %rax
  decq %rax
  ret

reset_pool:
  movq $0, mem_pool(%rip)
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

stack_ptr_relative_suffix:
  .ascii "(%rsp)"

hexmap: .ascii "0123456789ABCDEF"

.endif
