.ifndef EXPR
EXPR = 1
.include "src/lexer.s"
.section .text

push_op:
  # fetch the op_stack_ptr
  movq op_stack_ptr(%rip), %rax

  # write the token_type
  movw token_type(%rip), %dx
  movw %dx, (%rax)

  # write the valbuf
  movq valbuf(%rip), %rdx
  movq %rdx, 2(%rax)

  # move the pointer
  addq $sizeof_token, op_stack_ptr(%rip)
  ret

pop_op:
  # move the pointer backwards and fetch it
  subq $sizeof_token, op_stack_ptr(%rip)
  movq op_stack_ptr(%rip), %rax

  # move the type in tmp_toktyp
  movw (%rax), %dx
  movw %dx, tmp_toktyp(%rip)

  # move the valbuf in tmp_valbuf
  movq 2(%rax), %rdx
  movq %rdx, tmp_valbuf(%rip)
  ret

peek_op:
  call pop_op
  addq $sizeof_token, op_stack_ptr(%rip)
  ret

push_out:
  # fetch the op_stack_ptr
  movq out_stack_ptr(%rip), %rax

  # write the token_type
  movw token_type(%rip), %dx
  movw %dx, (%rax)

  # write the valbuf
  movq valbuf(%rip), %rdx
  movq %rdx, 2(%rax)

  # move the pointer
  addq $sizeof_token, out_stack_ptr(%rip)
  ret

push_tmp_out:
  # fetch the op_stack_ptr
  movq out_stack_ptr(%rip), %rax

  # write the token_type
  movw tmp_toktyp(%rip), %dx
  movw %dx, (%rax)

  # write the valbuf
  movq tmp_valbuf(%rip), %rdx
  movq %rdx, 2(%rax)

  # move the pointer
  addq $sizeof_token, out_stack_ptr(%rip)
  ret

# get the precedence for the operator in al
get_precendence:
  xor %rdx, %rdx

  # + and - have same precedence
  cmpb $'+', %al
  je precedence_found
  cmpb $'-', %al
  je precedence_found
  
  inc %rdx

  # * and / have the same precedence which is higher than + and -
  cmpb $'*', %al
  je precedence_found
  cmpb $'/', %al
  je precedence_found
  cmpb $'%', %al
  je precedence_found
  
  # -1 : invalid
  movq $-1, %rdx
precedence_found:
  movq %rdx, %rax
  ret

cmp_precedence:
  # find precedence of curr_token
  movb valbuf(%rip), %al
  call get_precendence

  movq %rax, %rdi

  # find precedence of tmp_token
  movb tmp_valbuf(%rip), %axl
  call get_precendence
  
  # subtract them
  subq %rdi, %rax
  ret

# parse expression from infix to postfix (RPN)
# using the shunting-yard algorithm
parse_expr:
  leaq operator_stack(%rip), %rax
  movq %rax, op_stack_ptr(%rip)
  leaq out_stack(%rip), %rax
  movq %rax, out_stack_ptr(%rip)
expr_loop:
  # get the next token
  call next_token
  
  # end of stream
  cmpw $TOKEN_EOF, token_type(%rip)
  je end_expr
  
  # end if line
  cmpw $TOKEN_EOL, token_type(%rip)
  je end_expr

  cmpw $TOKEN_NUM, token_type(%rip)
  jne is_op
  
  # push the number to the output stack
  call push_out

  jmp expr_loop
is_op:
  cmpw $TOKEN_OP, token_type(%rip)
  jne  end_expr

  cmpb $'(', valbuf(%rip)
  jne not_left_par
  
  # push onto the op stack
  call push_op

  jmp expr_loop
not_left_par:
  cmpb $')', valbuf(%rip)
  jne op_pop_loop
  
par_pop:
  leaq operator_stack(%rip), %rax
  cmpq %rax, op_stack_ptr(%rip)
  jl end_expr # error
  
  call pop_op
  cmpb $'(', tmp_valbuf(%rip)
  je end_par
  
  # move to output queue
  call push_tmp_out 

  jmp par_pop
end_par:

  jmp expr_loop
op_pop_loop:
  leaq operator_stack(%rip), %rax
  cmpq %rax, op_stack_ptr(%rip)
  je end_op_pop_loop # empty op stack

  # peek the operator on top
  call peek_op
  
  # if operator o2 is left parentheses stop
  cmpb $'(', tmp_valbuf(%rip)
  je end_op_pop_loop

  # compare the precedence of curr_token with tmp_token
  # if the precedence of tmp_token is bigger than the one of curr_token
  # continue otherwise stop
  call cmp_precedence
  cmp $0, %rax
  jl end_op_pop_loop

  # pop the operator
  call pop_op

  # move to output queue
  call push_tmp_out

  jmp op_pop_loop
end_op_pop_loop:

  # push to the op stack
  call push_op 

  jmp expr_loop
end_expr:
flush_loop:
  leaq operator_stack(%rip), %rax
  cmpq %rax, op_stack_ptr(%rip)
  je end_flush_loop # empty op stack
  
  call pop_op
  call push_tmp_out 

  jmp flush_loop
end_flush_loop:
  ret

.section .bss

OP_STACK_CAP = 512 * sizeof_token
operator_stack: .skip OP_STACK_CAP
op_stack_ptr:   .quad 0

OUT_STACK_CAP = 512 * sizeof_token
out_stack:      .skip OUT_STACK_CAP
out_stack_ptr:  .quad 0

tmp_token:
tmp_toktyp: .word 0
tmp_valbuf: .quad 0
.endif
