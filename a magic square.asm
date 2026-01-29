#elinor davidov -215028762

.data
msg_invalid: .asciz "Error: size must be odd and between 3 and 10 inclusive.\n"
newline:     .asciz "\n"
my_string_num:.asciz "     "   # 5 chars + null (used by format_number)
txt_row_sums:.asciz "Row sums: "
txt_col_sums:.asciz "Column sums: "
txt_diag_sums:.asciz "Diagonal sums: "
txt_welcome:.asciz "Welcome to the RISC-V Magic Square Generator!\n"
txt_input:.asciz "Enter the size of the square: "
txt_output:.asciz "Making square of size:  "
txt_bye:.asciz "\n Thank you for using this program!"

 .text
 .globl main


# Note on registers: s1 holds the size (callee-saved across calls),
# s3 holds total_alloc.

main:
    # Print welcome
    li a7, 4
    la a0, txt_welcome
    ecall

    # Prompt for input
    li a7, 4
    la a0, txt_input
    ecall

    # Read integer (syscall 5 returns in a0)
    li a7, 5
    ecall
    mv s1, a0            # s1 = size (saved register)

    # If user entered 0 -> exit program
    beq s1, zero, program_exit

    # Validate size (odd and in range). This function saves/restores registers internally.
    jal validate_size

    # Print message: making square
    li a7, 4
    la a0, txt_output
    ecall

    # Print the size value
    li a7, 1
    mv a0, s1
    ecall

    # Print newline
    li a7, 4
    la a0, newline
    ecall

    # -------------------------------
    # Allocate stack space for the square (size*size bytes), aligned to 4 bytes
    # We compute total_cells = size * size (one byte per cell).
    # If total_cells % 4 != 0, we add padding = 4 - (total_cells % 4).
    # We store total_alloc in s3 so we can free exactly that later.
    # fp will point to the start (base address) of the allocated array.
    # -------------------------------
    mul t0, s1, s1        # t0 = size^2 (number of bytes to allocate)
    li  t4, 4
    rem t1, t0, t4        # t1 = t0 % 4
    beq t1, zero, align_no_pad
    li  t2, 4
    sub t2, t2, t1        # t2 = padding = 4 - (t0 % 4)
    add t0, t0, t2        # t0 = total_alloc (bytes + padding)
align_no_pad:
    addi s3, t0, 0        # s3 = total_alloc (for later deallocation)
    sub t0, zero, t0      # t0 = -total_alloc (for stack growth)
    add sp, sp, t0        # allocate space on stack (stack grows downward)
    mv fp, sp             # fp will be base pointer for the square

    # Call main routines
    jal build_magic_square
    jal display_square
    jal check_square

    # Print goodbye
    li a7, 4
    la a0, txt_bye
    ecall

    # Free stack allocation
    add sp, sp, s3

program_exit:
    li a7, 10
    ecall

# -------------------------------
# build_magic_square
# Fill the allocated array (byte-per-cell) using a Siamese method.
# Stack usage: this function saves ra, s1, s2, s3 (so it can use them locally)
# Important notes:
# - fp points to the start of the array in memory (as bytes).
# - We use byte stores (sb) and byte loads (lb) when accessing elements.
# - The algorithm is adapted from the original code; we preserve index arithmetic in bytes.
# -------------------------------
build_magic_square:
    addi sp, sp, -16      # frame for ra, s1, s2, s3
    sw ra, 0(sp)
    sw s1, 4(sp)
    sw s2, 8(sp)
    sw s3, 12(sp)

    # t0 used here as a small loop counter for initialization
    li t0, 0
    mul a0, s1, s1        # a0 = size^2
    addi a0, a0, 1        # a0 = size^2 + 1 (used as loop boundary in original)

    # Initialize all cells to zero (byte-wise)
init_array_zero:
    add t1, fp, t0        # t1 = address (fp + offset)
    sb zero, 0(t1)        # store 0 into cell
    beq t0, a0, place_first_one
    addi t0, t0, 1
    j init_array_zero

place_first_one:
    # Place value 1 in the middle of the first row
    li a1, 1              # a1 = value to place
    li t1, 2
    div t1, s1, t1        # t1 = size / 2  (column middle)
    add t1, fp, t1        # pointer to middle cell of first row
    sb a1, 0(t1)          # store 1
    addi a1, a1, 1        # next value (2)
    mv a2, t1             # a2 = pointer to current cell
    addi t0, a0, 1        # t0 = size^2 + 2 (used for loop boundary)
    addi t2, s1, 1        # t2 = size + 1  (used in original logic)
    addi t3, s1, -1       # t3 = size - 1

# Main insertion loop: insert a1..size^2
fill_loop:
    beq a1, a0, build_done    # stop when a1 == size^2 + 1

    # compute index from pointer: a4 = a2 - fp
    sub a4, a2, fp

    # if in first row (index < size) -> special first-row wrap
    blt a4, s1, wrap_first_row

    # not first row: move up one row (subtract size)
    sub t1, a2, s1           # t1 = a2 - size (candidate pointer)
    rem t0, a4, s1           # t0 = column number (index % size)
    beq t3, t0, wrap_last_column   # if column == size-1 -> wrap last column case

    # normal move: shift to (row-1, col+1)
    sub s11, t1, fp
    addi s11, s11, 1
    add t1, fp, s11
    j cell_check

# Handle wrap from first row to last row
wrap_first_row:
    mul t6, t3, s1          # t6 = (size - 1) * size (start index of last row)
    sub a4, a2, fp
    rem a4, a4, s1          # column number
    sub s11, t1, fp
    add s11, t6, a4
    add t1, fp, s11         # pointer to (last row, same column)
    beq a4, t3, wrap_last_column
    sub s11, t1, fp
    addi s11, s11, 1
    add t1, fp, s11
    j cell_check

# Handle wrap for last column -> move left (column 0)
wrap_last_column:
    sub s11, t1, fp
    sub s11, s11, t3
    add t1, fp, s11
    j cell_check

# Check if target cell is free
cell_check:
    lb t4, 0(t1)            # load value at target
    bne t4, zero, move_down # if occupied -> move down
    mv a2, t1               # otherwise update current pointer
    j insert_value

# If target occupied: move down one row from current pointer
move_down:
    sub t4, a2, fp
    mul t6, s1, t3
    blt t4, t6, normal_down

    # special case: if current index is in the last row, wrap when moving down
    add t5, a2, s1
    addi a3, a0, 1
    sub t5, t5, fp
    rem t5, t5, a3
    add a2, fp, t5
    j insert_value

normal_down:
    add a2, a2, s1

# Write the value and continue
insert_value:
    sb a1, 0(a2)
    addi a1, a1, 1
    j fill_loop

build_done:
    # restore saved registers and return
    lw s3, 12(sp)
    lw s2, 8(sp)
    lw s1, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 16
    ret

# -------------------------------
# validate_size
# Ensures size in s1 is odd and between 3 and 10 inclusive.
# This function saves ra and s1 while it runs.
# -------------------------------
validate_size:
    addi sp, sp, -8
    sw ra, 0(sp)
    sw s1, 4(sp)

    li t0, 3
    li t1, 10
    blt s1, t0, size_error   # if s1 < 3 -> error
    bge s1, t1, size_error   # if s1 >= 10 -> error (note: original required <=10; maintain behavior)
    andi t2, s1, 1
    beq t2, zero, size_error # if even -> error

    lw s1, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 8
    ret

size_error:
    la a0, msg_invalid
    li a7, 4
    ecall
    j program_exit

# -------------------------------
# display_square
# Prints the square row by row. Uses format_number to print each cell.
# Saves ra and s1..s4 before use and restores them on exit.
# -------------------------------
display_square:
    addi sp, sp, -20
    sw ra, 0(sp)
    sw s1, 4(sp)
    sw s2, 8(sp)
    sw s3, 12(sp)
    sw s4, 16(sp)

    mul a3, s1, s1      # a3 = total cells
    li  s3, 0           # s3 = printed_cells counter
    li  s4, 0           # s4 = column counter
    addi s2, s1, 0      # s2 = size (temp copy)
    mv   t3, fp         # t3 points to current cell address

print_loop:
    beq s3, a3, display_done

    lb a1, 0(t3)        # load byte number into a1 for printing
    jal format_number   # prints a1 as padded number

    addi s3, s3, 1
    addi s4, s4, 1
    sub  s11, t3, fp    # compute index of t3 relative to fp (byte offset)
    addi s11, s11, 1
    add  t3, fp, s11    # move t3 to next byte
    beq  s2, s4, row_newline
    j    print_loop

row_newline:
    li a7, 4
    la a0, newline
    ecall
    li s4, 0
    j print_loop

display_done:
    lw s4, 16(sp)
    lw s3, 12(sp)
    lw s2, 8(sp)
    lw s1, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 20
    ret

# -------------------------------
# format_number
# Takes integer in a1 and prints it right-aligned to up to 3 digits followed by a space.
# Saves many temporaries on stack since function uses many registers.
# -------------------------------
format_number:
    addi sp, sp, -32
    sw s10, 0(sp)
    sw ra, 4(sp)
    sw t0, 8(sp)
    sw t1, 12(sp)
    sw a6, 16(sp)
    sw s9, 20(sp)
    sw t2, 24(sp)
    sw t4, 28(sp)

    li t0, 10
    li t1, 100
    li a6, 32           # ASCII space

    la s10, my_string_num
    li s9, 0
    sb s9, 4(s10)      # null terminator (not strictly required by ecall, but kept)

    blt a1, t0, one_digit_case
    bge a1, t1, three_digit_case

    # two-digit number
    div t2, a1, t0
    addi t2, t2, 48
    sb t2, 0(s10)

    rem t2, a1, t0
    addi t2, t2, 48
    sb t2, 1(s10)
    j end_keep

one_digit_case:
    addi t2, a1, 48
    sb t2, 0(s10)
    li t2, 32
    sb t2, 1(s10)
    sb t2, 2(s10)
    j end_keep

three_digit_case:
    div t2, a1, t1
    addi t2, t2, 48
    sb t2, 0(s10)

    div t2, a1, t0
    li t4, 10
    rem t2, t2, t4
    addi t2, t2, 48
    sb t2, 1(s10)

    rem t2, a1, t0
    addi t2, t2, 48
    sb t2, 2(s10)

end_keep:
    # print string
    li a7, 4
    la a0, my_string_num
    ecall

    # print a single space (syscall 11 prints a character)
    li a7, 11
    li a0, 32
    ecall

    # Restore saved registers and return
    lw t4, 28(sp)
    lw t2, 24(sp)
    lw s9, 20(sp)
    lw a6, 16(sp)
    lw t1, 12(sp)
    lw t0, 8(sp)
    lw ra, 4(sp)
    lw s10, 0(sp)
    addi sp, sp, 32
    ret

# -------------------------------
# check_square
# Sums rows, columns, and diagonals and prints the sums.
# Preserves s8..s11 and ra on entry.
# -------------------------------
check_square:
    addi sp, sp, -20
    sw ra, 0(sp)
    sw s8, 4(sp)
    sw s9, 8(sp)
    sw s10, 12(sp)
    sw s11, 16(sp)

    addi a2, s1, 0         # a2 = size
    mul s2, s1, s1         # s2 = size^2 (total cells)
    li a1, 0               # a1 will hold current running sum
    li t0, 0               # t0 = counter for how many items added to current sum

    mv s8, fp              # s8 = pointer used for row summing
    mv s9, fp              # s9 = pointer used for column summing
    mv s10, fp             # s10 = pointer used for diagonal 1
    addi a5, a2, -1
    add s11, fp, a5        # s11 = pointer to start of diagonal 2 (first row, last column)

    li t1, 0
    li t2, 0
    li t3, 0
    li t4, 0

sum_loop:
    blt t1, a2, row_sum
    blt t2, a2, col_sum
    blt t3, a2, diag1_sum
    blt t4, a2, diag2_sum
    j sum_done

row_sum:
    lb t5, 0(s8)
    add a1, a1, t5
    addi t0, t0, 1
    sub a5, s8, fp
    addi a5, a5, 1
    add s8, fp, a5
    beq t0, a2, print_row_sum
    j sum_loop

col_sum:
    lb t5, 0(s9)
    add a1, a1, t5
    addi t0, t0, 1
    sub a5, s9, fp
    add a5, a5, a2
    add s9, fp, a5
    beq t0, a2, print_col_sum
    j sum_loop

diag1_sum:
    lb t5, 0(s10)
    add a1, a1, t5
    addi t0, t0, 1
    addi t6, a2, 1
    sub a5, s10, fp
    add a5, a5, t6
    add s10, fp, a5
    addi t3, t3, 1
    beq t0, a2, print_diag1_sum
    j sum_loop

diag2_sum:
    lb t5, 0(s11)
    add a1, a1, t5
    addi t0, t0, 1
    addi t6, s1, -1
    sub a5, s11, fp
    add a5, a5, t6
    add s11, fp, a5
    addi t4, t4, 1
    beq t0, a2, print_diag2_sum
    j sum_loop

print_row_sum:
    beq t1, zero, row_sum_title
    addi t1, t1, 1
    j print_sum_val

row_sum_title:
    li a7, 4
    la a0, txt_row_sums
    ecall
    addi t1, t1, 1
    j print_sum_val

print_col_sum:
    beq t2, zero, col_sum_title
    addi t2, t2, 1
    add s9, fp, t2
    j print_sum_val

col_sum_title:
    li a7, 4
    la a0, newline
    ecall
    li a7, 4
    la a0, txt_col_sums
    ecall
    addi t2, t2, 1
    add s9, fp, t2
    j print_sum_val

print_diag1_sum:
    li a7, 4
    la a0, newline
    ecall
    li a7, 4
    la a0, txt_diag_sums
    ecall
    j print_sum_val

print_diag2_sum:
    j print_sum_val

print_sum_val:
    jal format_number    # prints a1 (sum) using format_number
    li a1, 0             # reset sum
    li t0, 0             # reset element counter
    j sum_loop

sum_done:
    lw s11, 16(sp)
    lw s10, 12(sp)
    lw s9, 8(sp)
    lw s8, 4(sp)
    lw ra, 0(sp)
    addi sp, sp, 20
    ret


# Notes for the reader (quick):
# - The magic square array is stored on the stack (fp points to its base). Each cell is one byte.
# - We padded the allocation so that later word accesses (lw/sw) used elsewhere will not fault from unaligned addresses.
# - Every function that uses s-registers or ra saves them on entry and restores them before returning.
# - format_number prints numbers using syscalls: print_string (a7=4) and print_char (a7=11).

