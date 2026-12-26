.ifndef INSTRUCTIONS
INSTRUCTIONS = 1

.section .rodata

extensions: .ascii "bwlq"

mnemonic_add:  .ascii "add"
mnemonic_sub:  .ascii "sub"
mnemonic_mul:  .ascii "mul"
mnemonic_imul: .ascii "imul"
mnemonic_div:  .ascii "div"
mnemonic_idiv: .ascii "idiv"
mnemonic_neg:  .ascii "neg"

mnemonic_or:  .ascii "or"
mnemonic_and: .ascii "and"
mnemonic_xor: .ascii "xor"
mnemonic_not: .ascii "not"

.endif
