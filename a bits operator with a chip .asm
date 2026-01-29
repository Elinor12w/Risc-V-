#Elinor Davidov-215028762
#  Lab 4-The user controls 32 LEDs using commands that turn bits on, off,
# or shift them.
#After each command, the LED states are printed as `#` for ON and `.` for OFF.

.data
newline: .asciz "\n"

.text
.globl main


main:
    # Save return address
    addi sp, sp, -4
    sw ra, 0(sp)

    li s0, 0             # Initialize LED register (all OFF)
    mv a0, s0
    jal print_led        # Print initial state

loop:
    # Read command char
    li a7, 12            # syscall: read char
    ecall
    mv a1, a0            # Save command in a1

    # Check if command needs an index (bit number)
    li t0, 's'
    beq a1, t0, read_index
    li t0, 'c'
    beq a1, t0, read_index
    li t0, 't'
    beq a1, t0, read_index
    j do_control         # If not, continue

read_index:
    # Read bit position (0–31)
    li a7, 5             # syscall: read int
    ecall
    mv a2, a0            # Save index in a2

do_control:
    mv a0, s0            # Pass LED state in a0
    jal led_control      # Call LED control
    mv s0, a0            # Save updated state

    mv a0, s0
    jal print_led        # Print new LED state

    j loop               # Repeat

end:
    lw ra, 0(sp)
    addi sp, sp, 4
    ret


print_led:
    mv t2, a0           # Copy LED state to t2
    li t0, 31           # Start from MSB (bit 31)

print_loop:
    srl t1, t2, t0      # Shift right by t0 to get bit
    andi t1, t1, 1      # Mask to get bit value (0 or 1)
    beqz t1, print_dot  # If 0, print '.'

print_hash:
    li a0, '#'          # Print '#'
    li a7, 11
    ecall
    j print_continue

print_dot:
    li a0, '.'          # Print '.'
    li a7, 11
    ecall

print_continue:
    addi t0, t0, -1     # Move to next bit
    bgez t0, print_loop # Loop while t0 >= 0

    la a0, newline
    li a7, 4            # Print newline
    ecall
    ret



led_control:
    li t0, 's'
    beq a1, t0, set_bit
    li t0, 'c'
    beq a1, t0, clear_bit
    li t0, 't'
    beq a1, t0, toggle_bit
    li t0, 'l'
    beq a1, t0, shift_left
    li t0, 'r'
    beq a1, t0, shift_right
    li t0, 'b'
    beq a1, t0, rotate_right
    li t0, 'd'
    beq a1, t0, rotate_left
    ret

set_bit:
    li t1, 1
    sll t1, t1, a2      # Shift 1 to bit a2
    or a0, a0, t1       # Set bit to 1
    ret

clear_bit:
    li t1, 1
    sll t1, t1, a2
    not t1, t1          # Create mask with 0 at a2
    and a0, a0, t1      # Clear bit
    ret

toggle_bit:
    li t1, 1
    sll t1, t1, a2
    xor a0, a0, t1      # Flip bit
    ret

shift_left:
    slli a0, a0, 1      # Logical shift left
    ret

shift_right:
    srli a0, a0, 1      # Logical shift right
    ret

rotate_right:
    andi t1, a0, 1      # Get LSB
    srli a0, a0, 1
    slli t1, t1, 31     # Move LSB to MSB
    or a0, a0, t1
    ret

rotate_left:
    srli t1, a0, 31     # Get MSB
    slli a0, a0, 1
    or a0, a0, t1
    ret
