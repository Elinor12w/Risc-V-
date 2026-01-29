# mytargil.S (Modified with comments)
# Purpose: Pigeonhole Sort - adjusted version with detailed comments for understanding
#Elinor Dvidov -215028762
#regsters:
# s3 = MAX         ; הערך המקסימלי שנקלט
# s4 = MIN         ; הערך המינימלי שנקלט
# s5 = RANGE       ; תחום הערכים (MAX - MIN + 1), לאחר עיגול למעלה ל־8
# s6 = holes_size  ; גודל בזיכרון של טבלת החורים (range * 4)
# s1 = array_ptr   ; מצביע למערך הראשי (בקלט, בפלט, ובמיון)
# s2 = array_end   ; כתובת הסיום של המערך (array + 32)
# t0 = holes_base  ; כתובת בסיס של טבלת החורים בזיכרון (stack)
# t1 = hole_index  ; אינדקס או אופרנד לכתובות חור
# t2 = hole_addr   ; כתובת של חור נוכחי (holes[i])
# t3 = hole_value  ; ערך במספר הופעות (holes[i])
# t4 = real_value  ; המספר המשוחזר מהאינדקס (i + MIN)

.eqv ECALL_PRINT_INT,     1
.eqv ECALL_PRINT_STRING,  4     
.eqv ECALL_READ_INT,      5      
.eqv ECALL_PRINT_CHAR,   11      
.eqv ECALL_EXIT,         10       
.eqv NUMS, 8                      # number of integers to sort

.data
prompt:     .asciz "Please input 8 integers:\n"
input_msg:  .asciz "Number: "
output_msg: .asciz "Sorted numbers:\n"
array:      .space 32              # space to store 8 integers (4 bytes each)

.text
.align 2
.globl myexercise

myexercise:
    # Save return address and s-registers (function prologue)
    addi sp, sp, -36
    sw ra, 32(sp)
    sw s0, 28(sp)
    sw s1, 24(sp)
    sw s2, 20(sp)
    sw s3, 16(sp)
    sw s4, 12(sp)
    sw s5, 8(sp)
    sw s6, 4(sp)
    addi s0, sp, 36

    # Prepare pointers and initialize min/max values
    la s1, array            # Pointer to beginning of array
    addi s2, s1, 32         # Pointer to end of array
    li s3, 0x80000000       # s3 = max initialized to very small number
    li s4, 0x7FFFFFFF       # s4 = min initialized to very large number

    # Print initial prompt
    li a7, ECALL_PRINT_STRING
    la a0, prompt
    ecall

input_loop:
    li a7, ECALL_PRINT_STRING
    la a0, input_msg
    ecall

    li a7, ECALL_READ_INT
    ecall

    sw a0, 0(s1)

    bgt a0, s3, set_max
    j check_min
set_max:
    mv s3, a0

check_min:
    blt a0, s4, set_min
    j next_input
set_min:
    mv s4, a0

next_input:
    addi s1, s1, 4
    blt s1, s2, input_loop

    # Calculate range = max - min + 1
    sub s5, s3, s4
    addi s5, s5, 1

    # Round range up to multiple of 8 for memory alignment
    addi t0, s5, 7
    srli t0, t0, 3
    slli t0, t0, 3
    mv s5, t0  # s5 now holds adjusted range

    # Allocate space for holes on the stack
    slli s6, s5, 2          # s6 = size in bytes = range * 4
    sub sp, sp, s6
    mv t0, sp              # t0 = base of holes
    add t1, sp, s6         # t1 = end of holes

zero_holes:
    sw zero, 0(t0)         # initialize each hole to 0
    addi t0, t0, 4
    blt t0, t1, zero_holes

    # Populate holes: count frequency of each number
    la s1, array
    addi s2, s1, 32
    mv t0, sp              # base of holes array

fill_holes:
    lw t1, 0(s1)           # load number from array
    sub t1, t1, s4         # offset by min to get index
    slli t2, t1, 2         # t2 = index * 4 (word size)
    add t2, t0, t2         # t2 = address of hole
    lw  t3, 0(t2)          # read count
    addi t3, t3, 1         # increment count
    sw  t3, 0(t2)          # store back to hole
    addi s1, s1, 4         # next number
    blt s1, s2, fill_holes

    # Reconstruct sorted array from holes
    li t1, 0               # index in holes
    la s1, array           # start writing back to array
    mv t0, sp              # base of holes array

sort_loop:
    slli t2, t1, 2         # t2 = index * 4
    add t2, t0, t2         # address of hole[i]
    lw t3, 0(t2)           # t3 = count at hole[i]

hole_copy:
    beq t3, zero, next_hole
    add t4, t1, s4         # t4 = original value = index + min
    sw t4, 0(s1)           # store in array
    addi s1, s1, 4
    addi t3, t3, -1
    j hole_copy

next_hole:
    addi t1, t1, 1
    blt t1, s5, sort_loop

    # Print sorted array
    li a7, ECALL_PRINT_STRING
    la a0, output_msg
    ecall

    la s1, array
    addi s2, s1, 32

print_loop:
    lw a0, 0(s1)
    li a7, ECALL_PRINT_INT
    ecall

    li a0, '\n'
    li a7, ECALL_PRINT_CHAR
    ecall

    addi s1, s1, 4
    blt s1, s2, print_loop

    # Restore stack and return (function epilogue)
    add sp, sp, s6         # free holes space
    lw ra, 32(sp)
    lw s0, 28(sp)
    lw s1, 24(sp)
    lw s2, 20(sp)
    lw s3, 16(sp)
    lw s4, 12(sp)
    lw s5, 8(sp)
    lw s6, 4(sp)
    addi sp, sp, 36
    ret


#Please input 8 integers:
#Number: 2
#Number: 4
#Number: 6
#Number: 8
#Number: 7
#Number: 5
#Number: 1
#Number: 0
#Sorted numbers:
#0
#1
#2
#4
#5
#6
#7
#8
#Please input 8 integers:
#Number: -7
##Number: -6
#Number: -6
#Number: -1
#Number: 0
#Number: 4
#Number: 4
#Number: 5
#Sorted numbers:
#-7
#-6
#-6
#-1
#0
#4
#4
#5

