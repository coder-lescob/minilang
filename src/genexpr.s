.ifndef GENEXPR
GENEXPR = 1

.include "src/expr.s"

.section .text
# the most naive way to traduce an expression into assembly code
naive_expr_codegen:
  leaq out_stack(%rip), %r10
naive_expr_loop:
  movq out_stack_ptr(%rip), %rax
  cmpq %rax, %r10
  je end_naive_expr_loop
  
  push %r10
  cmpw $TOKEN_NUM, (%r10)
  je naive_expr_num
  cmpw $TOKEN_OP, (%r10)
  je naive_expr_op
  
continue_naive_expr_loop:
  pop %r10
  addq $sizeof_token, %r10
  jmp naive_expr_loop
end_naive_expr_loop:
  ret

naive_expr_num:
  # mov $0xNUM, %register
  call emit_mov
  movq 2(%r10), %rax
  call emit_imm
  call emit_comma
  call emit_acc
  call emit_newline
  
  # push it.
  call emit_push
  call emit_acc
  call emit_newline

  jmp continue_naive_expr_loop

naive_expr_op:
  # pop %rax
  call emit_pop
  call emit_d_reg
  call emit_newline

  # pop %rdx
  call emit_pop
  call emit_acc
  call emit_newline

  # do the operation;
  cmpq $'+', 2(%r10)
  jne naive_expr_op_not_plus

  # addition
  # add %rdx, %rax
  call emit_add
  call emit_d_reg
  call emit_comma
  call emit_acc
  call emit_newline

  jmp end_naive_expr_op
naive_expr_op_not_plus:
  cmpq $'-', 2(%r10)
  jne naive_expr_op_not_minus
  
  # sub %rdx, %rax
  call emit_sub
  call emit_d_reg
  call emit_comma
  call emit_acc
  call emit_newline

  jmp end_naive_expr_op
naive_expr_op_not_minus:
  cmpq $'*', 2(%r10)
  jne naive_expr_op_not_mul
  
  # imul %rdx, %rax
  call emit_mul
  call emit_d_reg
  call emit_comma
  call emit_acc
  call emit_newline
  
  jmp end_naive_expr_op
naive_expr_op_not_mul:
  cmpq $'/', 2(%r10)
  jne end_naive_expr_op
  
  # movq %rdx, %rcx
  call emit_mov
  call emit_d_reg
  call emit_comma
  call emit_c_reg
  call emit_newline

  # cqto
  call emit_cqto
  call emit_newline

  # idiv %rcx
  call emit_div
  call emit_c_reg
  call emit_newline 
end_naive_expr_op:
  
  # push %rax
  call emit_push
  call emit_acc
  call emit_newline

  jmp continue_naive_expr_loop

# emit the instruction loaded in %rsi
emit_instruction:
  mov $1, %rax
  mov $1, %rdi
  mov $7, %rdx
  syscall
  ret

emit_push:
  leaq instr_push(%rip), %rsi
  call emit_instruction
  ret

emit_pop:
  leaq instr_pop(%rip), %rsi
  call emit_instruction
  ret

emit_mov:
  leaq instr_mov(%rip), %rsi
  call emit_instruction
  ret

emit_add:
  leaq instr_add(%rip), %rsi
  call emit_instruction
  ret

emit_sub:
  leaq instr_sub(%rip), %rsi
  call emit_instruction
  ret

emit_mul:
  leaq instr_mul(%rip), %rsi
  call emit_instruction
  ret

emit_div:
  leaq instr_div(%rip), %rsi
  call emit_instruction
  ret

emit_xor:
  leaq instr_xor(%rip), %rsi
  call emit_instruction
  ret

emit_cqto:
  leaq instr_cqto(%rip), %rsi
  call emit_instruction
  ret

emit_imm:
  # save the immediate
  push %rax

  # write prefix
  mov $1, %rax
  mov $1, %rdi
  lea heximmprefix(%rip), %rsi
  mov $3, %rdx
  syscall
  
  # r10 is the index of the highest 4 bit value
  movq $60, %r10
hexloop:
  cmpq $0, %r10
  jl end_hexloop
  
  movq (%rsp), %r11

  # shift amount by the amount needed
  movq %r10, %rcx
  sarq %cxl, %r11
  andq $0x0F, %r11
  
  # move the shift amount to ram
  movb %r11b, hex_char(%rip)
  addb $'0', hex_char(%rip)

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

emit_acc:
  mov $1, %rax
  mov $1, %rdi
  lea accumulator_register(%rip), %rsi
  mov $4, %rdx
  syscall
  ret

emit_d_reg:
  mov $1, %rax
  mov $1, %rdi
  lea d_register(%rip), %rsi
  mov $4, %rdx
  syscall
  ret

emit_c_reg:
  mov $1, %rax
  mov $1, %rdi
  lea c_register(%rip), %rsi
  mov $4, %rdx
  syscall
  ret

emit_newline:
  mov $1, %rax
  mov $1, %rdi
  lea nl(%rip), %rsi
  mov $1, %rdx
  syscall
  ret

emit_comma:
  mov $1, %rax
  mov $1, %rdi
  lea comma(%rip), %rsi
  mov $1, %rdx
  syscall
  ret

.section .bss
hex_char: .byte 0

.section .rodata
instr_push: .ascii "  push "
instr_pop:  .ascii "  pop  "
instr_mov:  .ascii "  mov  "
instr_add:  .ascii "  add  "
instr_sub:  .ascii "  sub  "
instr_mul:  .ascii "  imul "
instr_div:  .ascii "  idiv "
instr_xor:  .ascii "  xor  "
instr_cqto: .ascii "  cqto "
nl:         .ascii "\n"
comma:      .ascii ","

accumulator_register:
  .ascii "%rax"
  .ascii "%eax"
  .ascii "%ax "
  .ascii "axl "

d_register:
  .ascii "%rdx"
  .ascii "%edx"
  .ascii "%dx "
  .ascii "%dxl"

c_register:
  .ascii "%rcx"
  .ascii "%ecx"
  .ascii "%cx "
  .ascii "%cxl"

heximmprefix: .ascii "$0x"
hexprefix: .ascii "0x"
hexmap: .ascii "0123456789ABCDEF"

.endif
