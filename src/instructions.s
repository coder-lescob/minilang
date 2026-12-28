.ifndef INSTRUCTIONS
INSTRUCTIONS = 1

.include "src/genexpr.s"

.section .text

display_mem:                                   
  cmpq $NUM_REG, %rax                          
  jb   display_reg                             
                                               
  subq $NUM_REG, %rax                          
  movb arithmetic_kind(%rip), %cl              
  salq %cl, %rax                               
  negq %rax                                    
  call print_offset_ahead_rsp                  
                                               
  ret                                          
display_reg:                                   
  cmpb $ARITHMETIC_8, arithmetic_kind(%rip)
  jne not_arith8
  
  call print_reg8

  ret
not_arith8:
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
  movzbq arithmetic_kind(%rip), %r10
  leaq arithmetic_offset(%rip), %r11
  movq (%r11, %r10, 8), %r10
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

print_imm:
  pushq %rax
  movq $1, %rax
  movq $1, %rdi
  leaq immprefix(%rip), %rsi
  movq $1, %rdx
  syscall
  popq %rax
  
  call print_hex

  ret

print_arg_sep:
  movq $1, %rax
  movq $1, %rdi
  leaq next_arg(%rip), %rsi
  movq $2, %rdx
  syscall
  ret

print_eoi:
  movq $1, %rax
  movq $1, %rdi
  leaq nl(%rip), %rsi
  movq $1, %rdx
  syscall
  ret

display_extension:
  movq $1, %rax
  movq $1, %rdi
  movzbq arithmetic_kind(%rip), %rsi
  leaq extensions(, %rsi, 2), %rsi
  movq $2, %rdx
  syscall
  ret

print_mov_mnemonic:
  # print the mov mnemonic
  movq $1, %rax
  movq $1, %rdi
  leaq mnemonic_mov(%rip), %rsi
  movq $3, %rdx
  syscall
  
  # display the wideness extensions
  call display_extension

  ret

print_add_mnemonic:
  # print the add mnemonic
  movq $1, %rax
  movq $1, %rdi
  leaq mnemonic_add(%rip), %rsi
  movq $3, %rdx
  syscall
  
  # display the wideness extension
  call display_extension

  ret

print_sub_mnemonic:
  # print the sub mnemonic
  movq $1, %rax
  movq $1, %rdi
  leaq mnemonic_sub(%rip), %rsi
  movq $3, %rdx
  syscall
  
  # display the wideness extension
  call display_extension
  ret

print_xor_mnemonic:
  # print the xor mnemonic
  movq $1, %rax
  movq $1, %rdi
  leaq mnemonic_xor(%rip), %rsi
  movq $3, %rdx
  syscall
  
  # display the wideness extension
  call display_extension
  ret

print_div_mnemonic:
  # print the div mnemonic
  movq $1, %rax
  movq $1, %rdi
  leaq mnemonic_div(%rip), %rsi
  movq $3, %rdx
  syscall
  
  # display the wideness extension
  call display_extension
  ret

print_imul_mnemonic:
  # print the imul mnemonic
  movq $1, %rax
  movq $1, %rdi
  leaq mnemonic_imul(%rip), %rsi
  movq $4, %rdx
  syscall

  # display the wideness extension
  call display_extension
  ret

print_op_mnemonic:
  # print the operation's mnemonic
  cmpb $'+', %dl
  jne .L1
  
  call print_add_mnemonic

  ret
.L1:
  cmpb $'-', %dl
  jne .L2

  call print_sub_mnemonic

  ret
.L2:
  cmpb $'*', %dl
  jne .L3
  
  call print_imul_mnemonic

  ret
.L3:
  int3 # NOT IMPLEMENTED YET
  ret

emit_move_num:
  # print the mnemonic
  pushq %rax
  pushq %rdi
  call print_mov_mnemonic
  
  # display the immediate
  popq %rax
  call print_imm
  
  call print_arg_sep

  # displays the allocated mem (arg1 %rax)
  popq %rax
  call display_mem

  call print_eoi
  ret

emit_mov_reg_reg:
  # mov %regA, %regA is useless
  cmpq %rax, %rdi
  je .Lmov_A2A_useless
  # print the mnemonic
  pushq %rax
  pushq %rdi
  call print_mov_mnemonic
  
  # display the newest mem slot
  popq %rax
  call display_mem
  
  # display a comma
  call print_arg_sep
  
  # display the oldest mem slot
  popq %rax
  call display_mem
  
  # end of instruction 
  call print_eoi
.Lmov_A2A_useless:
  ret

emit_xor_reg_reg:
  # print the mnemonic
  pushq %rax
  pushq %rdi
  call print_xor_mnemonic
  
  # display the newest mem slot
  popq %rax
  call display_mem
  
  # display a comma
  call print_arg_sep
  
  # display the oldest mem slot
  popq %rax
  call display_mem
  
  # end of instruction 
  call print_eoi
  ret

emit_op_num:
  # print the mnemonic
  pushq %rax
  pushq %rdi
  call print_op_mnemonic

  # display the immediate
  popq %rax
  call print_imm

  call print_arg_sep

  # displays the allocated mem (arg1 %rax)
  popq %rax
  call display_mem
  call print_eoi
  ret

emit_op_reg_reg:
  # print the mnemonic
  pushq %rax
  pushq %rdi
  call print_op_mnemonic
  
  # display the newest mem slot
  popq %rax
  call display_mem
  
  # display a comma
  call print_arg_sep
  
  # display the oldest mem slot
  popq %rax
  call display_mem
  
  # end of instruction 
  call print_eoi
  ret

emit_div_reg:
  pushq %rax
  call print_div_mnemonic

  popq %rax
  call display_mem
  call print_eoi
  ret

.section .rodata

arithmetic_offset:
  .quad 4
  .quad 12
  .quad 28
  .quad 60

extensions: .ascii "b w l q "

mnemonic_mov:  .ascii "mov"
mnemonic_add:  .ascii "add"
mnemonic_sub:  .ascii "sub"
mnemonic_imul: .ascii "imul"
mnemonic_div:  .ascii "div"
mnemonic_idiv: .ascii "idiv"
mnemonic_neg:  .ascii "neg"

mnemonic_or:  .ascii "or"
mnemonic_and: .ascii "and"
mnemonic_xor: .ascii "xor"
mnemonic_not: .ascii "not"

immprefix: .ascii "$"
next_arg:  .ascii ", "
nl:        .ascii "\n"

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
  .ascii "%r12    "
  .ascii "%r13    "
  .ascii "%r14    "
  .ascii "%r15    "
                                             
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
  .ascii "%r12d   "
  .ascii "%r13d   "
  .ascii "%r14d   "
  .ascii "%r15d   "
                                             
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
  .ascii "%r12w   "
  .ascii "%r13w   "
  .ascii "%r14w   "
  .ascii "%r15w   "
                                             
registers8:                                  
  .ascii "%al     "                          
  .ascii "%bl     "                          
  .ascii "%cl     "                          
  .ascii "%dl     "                          
  .ascii "%sil    "                          
  .ascii "%dil    "                          
  .ascii "%r8b    "                          
  .ascii "%r9b    "                          
  .ascii "%r10b   "                          
  .ascii "%r11b   "                          
  .ascii "%r12b   "
  .ascii "%r13b   "
  .ascii "%r14b   "
  .ascii "%r15b   "

hexmap: .ascii "0123456789ABCDEF"
hex_prefix: .ascii "0x"

.endif
