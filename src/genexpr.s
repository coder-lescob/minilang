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
  
  leaq out_stack(%rip), %r10
expr_codegen_loop:
  cmpq %r10, out_stack_ptr(%rip)
  je end_expr_codegen_loop

  pushq %r10
  cmpw $TOKEN_NUM, (%r10)
  jne codegen_maybe_op

  cmpw $TOKEN_OP, sizeof_token(%r10)
  jne .L0
  
  # in X86-64 you cannot divide by a constant on it's own...
  cmpb $'/', (sizeof_token + 2)(%r10)
  je .L0
  cmpb $'%', (sizeof_token + 2)(%r10)
  je .L0
  
  # emits an op with num
  call get_last_allocated
  movq 2(%r10), %rdi
  movb (sizeof_token + 2)(%r10), %dl
  call emit_op_num

  # consume operator
  addq $sizeof_token, (%rsp)

  jmp continue_expr_codegen_loop
.L0:
  # after operator number or nothing, do not check...
  # allocate to the pool
  call alloc_to_pool
  
  # emits a move num.
  movq 2(%r10), %rdi
  call emit_move_num
  
  jmp continue_expr_codegen_loop
codegen_maybe_op:
  cmpw $TOKEN_OP, (%r10)
  jne end_expr_codegen_loop

  cmpb $'/', 2(%r10)
  je .L4
  cmpb $'%', 2(%r10)
  jne expr_not_div
.L4:

  # print instructions to overcome the division's X86-64 quirks
  # get the last register allocated aka the divisor aka %NEWEST
  call get_last_allocated

  # the one before is our dividend aka %OLDEST
  decq %rax
  pushq %rax
  incq %rax
  pushq %rax

  # Now %OLDEST and %NEWEST are both in the stack such that rsp points to %NEWEST
  # (the stack grows downwards)
  # [NEWEST][OLDEST] ... [ ]
  # ^ %rsp               ^ rbp
  
  # since in X86-64 %A and %D are clobbered by division
  # we must save them in two temps registers 
  # (or not it depends if we need them clobbered or not)
  
  # shall we save %A ?
  cmpq $1, %rax # compare rax - 1 with 0 <=> compare rax with 1
  je   .La_is_already_input_do_not_save

  # mov %a, %tmp
  call alloc_tmp_for_div
  xorq %rdi, %rdi
  call emit_mov_reg_reg
.La_is_already_input_do_not_save:
  
  # shall we save %D ?
  cmpq $4, mem_pool(%rip)
  jb   .Ld_not_used_do_not_save

  # mov %d, %tmp1 
  call alloc_tmp_for_div
  movq $3, %rdi
  call emit_mov_reg_reg

.Ld_not_used_do_not_save:

  # we must move our dividend to %A and empty out %D (or sign extend it if we do signed division), 
  # the second can stay where is was
  
  # mov %OLDEST, %a
  xorq %rax, %rax
  movq 8(%rsp), %rdi
  call emit_mov_reg_reg

  # xor %d, %d
  movq $3, %rax
  movq %rax, %rdi
  call emit_xor_reg_reg

  # div %NEWEST
  popq %rax
  call emit_div_reg
  
  # the result of the divsion is inside %A and the result of the modulo inside %D
  # move the correct one according to the operation
  cmpb $'%', 2(%r10)
  jne .L5
  
  # modulo
  # mov %d, %OLDEST
  movq (%rsp), %rax
  movq $3, %rdi
  call emit_mov_reg_reg

  jmp .L6
.L5:
  # division
  # mov %a, %OLDEST
  movq (%rsp), %rax
  xorq %rdi, %rdi
  call emit_mov_reg_reg
.L6:
  
  # now we can restore the values of %A and %D
  # by first poping from the stack the temps
  # then moving them in %A and %D respectively
  
  # shall we restore %D ?
  cmpq $4, mem_pool(%rip)
  jb   .Ld_unused_do_not_restore
  
  # verify if restoring would overwrite %D's true value
  cmpq $3, (%rsp)
  je .Ld_was_res_do_not_restore
  
  # mov %tmp, %d
  call dealloc_from_pool
  movq %rax, %rdi
  movq $3, %rax
  call emit_mov_reg_reg
  
.Ld_was_res_do_not_restore:
.Ld_unused_do_not_restore:
  # verify if restoring %A would overwrite result
  # aka %A must be clobbered to the result
  cmpq $0, (%rsp)
  je .La_was_res_do_not_restore
  
  # mov %tmp1, %a
  call dealloc_from_pool

  movq %rax, %rdi
  xorq %rax, %rax
  call emit_mov_reg_reg

.La_was_res_do_not_restore:
  # deallocate %NEWEST from the pool
  call dealloc_from_pool
  popq %rax
  
  jmp continue_expr_codegen_loop
expr_not_div:
  # OLDEST = OLDEST <op> NEWEST; deallocate NEWEST
  call dealloc_from_pool
  movq %rax, %rdi
  call get_last_allocated
  movb 2(%r10), %dl
  call emit_op_reg_reg

continue_expr_codegen_loop:
  // restore %r10 from the stack (clobbered by the rest of the codegen in the middle)
  popq %r10
  addq $sizeof_token, %r10 # move to next token
  jmp expr_codegen_loop
end_expr_codegen_loop:
  ret

# **Pool strategy**: we use a single number N to keep track of used registers
# N is the number of used registers when you allocate a register you increment that number
# The register index is the previous value before the register allocation.
# Then you index your register number in a table to get what register you should print.
# The index of the latest allocated register is N - 1, the one before is N - 2 ...
# X_latest_allocated = N - 1

alloc_to_pool:
  movq mem_pool(%rip), %rax
  incq mem_pool(%rip)
  ret

# allocated to the pool for a divsion set a flag if %D was avoided to be clobbered
# this flag is then used to deallocate if needed
alloc_tmp_for_div:
  cmpq $3, mem_pool(%rip)
  jne  .L7
  
  # You wanted to allocate %D ?
  # %D is clobbered in divsion, so let me help you.
  movb $1, mem_pool_flag(%rip)
  incq mem_pool(%rip)
.L7:
  movq mem_pool(%rip), %rax
  incq mem_pool(%rip)
  ret

dealloc_from_pool:
  decq mem_pool(%rip)
  movq mem_pool(%rip), %rax
  
  cmpb $0, mem_pool_flag(%rip)
  je .L8
  cmpq $3, %rax
  jne .L8
  
  # free up %D for use
  movb $0, mem_pool_flag(%rip)
  decq mem_pool(%rip)
  decq %rax
.L8: # all good
  ret

get_last_allocated:
  movq mem_pool(%rip), %rax
  decq %rax
  ret

reset_pool:
  movb $0, mem_pool_flag(%rip)
  movq $0, mem_pool(%rip)
  ret

.section .bss

mem_pool:        .quad 0
mem_pool_flag:   .byte 0
arithmetic_kind: .byte 0

hex_char: .byte 0

.section .rodata

ARITHMETIC_8  = 0
ARITHMETIC_16 = 1
ARITHMETIC_32 = 2
ARITHMETIC_64 = 3

stack_ptr_relative_suffix:
  .ascii "(%rsp)"

.endif
