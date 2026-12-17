.global _start

.text
_start:
  ; read and prints
  call repeat

  ; exit the program with code 0
  mov $0x3c, %rax
  mov $0, %rdi
  syscall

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

repeat:
  ; read the buffer
  call read_buf
  
  ; for now print it
  call print_buf

  ret
  
.bss

; variables
bufcap = 512
buflen: .quad 0
buf:    .skip bufcap
