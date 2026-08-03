# ============================================================
# Pattern Generator - MIPS Assembly (MARS compatible)
# Patterns: Number Pyramid, Pascal Triangle, Star Pattern
# ============================================================
# Usage via syscall interface:
#   $a0 = pattern type: 1=Number Pyramid, 2=Pascal Triangle, 3=Star Pattern
#   $a1 = number of rows (N)
# Output is printed directly via syscall print_string / print_int / print_char
# ============================================================

.data
    newline:    .asciiz "\n"
    space:      .asciiz " "
    star:       .asciiz "*"
    prompt_type:.asciiz "Enter pattern type (1=Number Pyramid, 2=Pascal Triangle, 3=Star Pattern): "
    prompt_rows:.asciiz "Enter number of rows (1-15): "
    sep_line:   .asciiz "--------------------------------------------\n"
    title1:     .asciiz "        *** NUMBER PYRAMID ***\n"
    title2:     .asciiz "        *** PASCAL TRIANGLE ***\n"
    title3:     .asciiz "        *** STAR PATTERN ***\n"

    pascal:     .space 256   # 16x16 array of words (pascal[i][j] = C(i,j))
                             # stored row-major, index = i*16 + j

.text
.globl main

# ============================================================
# MAIN - Entry point
# ============================================================
main:
    # Print prompt for pattern type
    li   $v0, 4
    la   $a0, prompt_type
    syscall

    # Read pattern type
    li   $v0, 5
    syscall
    move $t0, $v0           # t0 = pattern type

    # Print prompt for rows
    li   $v0, 4
    la   $a0, prompt_rows
    syscall

    # Read number of rows
    li   $v0, 5
    syscall
    move $t1, $v0           # t1 = N rows

    # Print separator
    li   $v0, 4
    la   $a0, sep_line
    syscall

    # Dispatch based on pattern type
    li   $t2, 1
    beq  $t0, $t2, do_pyramid

    li   $t2, 2
    beq  $t0, $t2, do_pascal

    li   $t2, 3
    beq  $t0, $t2, do_star

    j    exit_program

# ============================================================
# PATTERN 1: NUMBER PYRAMID
# For row i (1..N), print (N-i) spaces, then numbers 1..i
# Example (N=5, row 3):  "  1 2 3"
# ============================================================
do_pyramid:
    li   $v0, 4
    la   $a0, title1
    syscall

    li   $s0, 1             # i = 1 (current row)
    move $s1, $t1           # s1 = N

pyramid_row_loop:
    bgt  $s0, $s1, pyramid_done

    # Print (N - i) leading spaces
    sub  $t3, $s1, $s0      # t3 = N - i spaces
    li   $t4, 0             # space counter
pyramid_space_loop:
    bge  $t4, $t3, pyramid_space_done
    li   $v0, 4
    la   $a0, space
    syscall
    addi $t4, $t4, 1
    j    pyramid_space_loop
pyramid_space_done:

    # Print numbers 1 .. i
    li   $t5, 1             # j = 1
pyramid_num_loop:
    bgt  $t5, $s0, pyramid_num_done

    li   $v0, 1
    move $a0, $t5
    syscall

    # Print space between numbers (not after last)
    beq  $t5, $s0, pyramid_no_space
    li   $v0, 4
    la   $a0, space
    syscall
pyramid_no_space:

    addi $t5, $t5, 1
    j    pyramid_num_loop
pyramid_num_done:

    # Newline
    li   $v0, 4
    la   $a0, newline
    syscall

    addi $s0, $s0, 1
    j    pyramid_row_loop

pyramid_done:
    j    exit_program


# ============================================================
# PASCAL TRIANGLE
# C(i,j) = C(i-1,j-1) + C(i-1,j),  C(i,0)=C(i,i)=1
# Print centered with spaces
# ============================================================
do_pascal:
    li   $v0, 4
    la   $a0, title2
    syscall

    # Build Pascal table in memory: pascal[i*16+j]
    # Base address of pascal array in $s5
    la   $s5, pascal
    move $s1, $t1           # N rows

    li   $s0, 0             # i = 0
pascal_build_outer:
    bgt  $s0, $s1, pascal_print_phase

    li   $s2, 0             # j = 0
pascal_build_inner:
    bgt  $s2, $s0, pascal_build_next_row

    # Compute offset = (i*16 + j) * 4
    mul  $t3, $s0, 16
    add  $t3, $t3, $s2
    sll  $t3, $t3, 2        # *4 bytes

    # Check if j==0 or j==i => 1
    beqz $s2, pascal_set_one
    beq  $s2, $s0, pascal_set_one

    # Otherwise C(i,j) = C(i-1,j-1) + C(i-1,j)
    # C(i-1, j-1)
    sub  $t4, $s0, 1        # i-1
    sub  $t5, $s2, 1        # j-1
    mul  $t6, $t4, 16
    add  $t6, $t6, $t5
    sll  $t6, $t6, 2
    add  $t6, $s5, $t6
    lw   $t6, 0($t6)

    # C(i-1, j)
    mul  $t7, $t4, 16
    add  $t7, $t7, $s2
    sll  $t7, $t7, 2
    add  $t7, $s5, $t7
    lw   $t7, 0($t7)

    add  $t6, $t6, $t7
    add  $t8, $s5, $t3
    sw   $t6, 0($t8)
    j    pascal_build_col_done

pascal_set_one:
    li   $t6, 1
    add  $t8, $s5, $t3
    sw   $t6, 0($t8)

pascal_build_col_done:
    addi $s2, $s2, 1
    j    pascal_build_inner

pascal_build_next_row:
    addi $s0, $s0, 1
    j    pascal_build_outer

pascal_print_phase:
    li   $s0, 0             # i = 0
pascal_print_row:
    bgt  $s0, $s1, pascal_done

    # Leading spaces: (N - i) * 2
    sub  $t3, $s1, $s0      # (N - i)
    mul  $t3, $t3, 2
    li   $t4, 0
pascal_lead_space:
    bge  $t4, $t3, pascal_lead_done
    li   $v0, 4
    la   $a0, space
    syscall
    addi $t4, $t4, 1
    j    pascal_lead_space
pascal_lead_done:

    # Print values C(i, 0) .. C(i, i)
    li   $s2, 0
pascal_print_vals:
    bgt  $s2, $s0, pascal_print_vals_done

    mul  $t3, $s0, 16
    add  $t3, $t3, $s2
    sll  $t3, $t3, 2
    add  $t3, $s5, $t3
    lw   $a0, 0($t3)
    li   $v0, 1
    syscall

    # 4 spaces between elements for alignment
    li   $v0, 4
    la   $a0, space
    syscall
    syscall
    syscall
    syscall

    addi $s2, $s2, 1
    j    pascal_print_vals

pascal_print_vals_done:
    li   $v0, 4
    la   $a0, newline
    syscall

    addi $s0, $s0, 1
    j    pascal_print_row

pascal_done:
    j    exit_program


# ============================================================
# STAR PATTERN - Diamond / Hollow Diamond hybrid
# Upper half: row i (1..N) => (N-i) spaces, (2i-1) stars
# Lower half: row i (N-1..1) => (N-i) spaces, (2i-1) stars
# ============================================================
do_star:
    li   $v0, 4
    la   $a0, title3
    syscall

    move $s1, $t1           # N

    # Upper half: i = 1 to N
    li   $s0, 1
star_upper_loop:
    bgt  $s0, $s1, star_lower_start

    # Leading spaces: N - i
    sub  $t3, $s1, $s0
    li   $t4, 0
star_up_space:
    bge  $t4, $t3, star_up_space_done
    li   $v0, 4
    la   $a0, space
    syscall
    addi $t4, $t4, 1
    j    star_up_space
star_up_space_done:

    # Stars: 2*i - 1
    mul  $t3, $s0, 2
    sub  $t3, $t3, 1
    li   $t4, 0
star_up_stars:
    bge  $t4, $t3, star_up_stars_done

    # First or last star in row => always print
    # For hollow effect on rows > 1: print star only at j==0 or j==count-1
    beq  $s0, 1, star_up_print_all   # row 1: always solid
    beq  $s0, $s1, star_up_print_all # last row: solid

    beqz $t4, star_up_print_star
    sub  $t5, $t3, 1
    beq  $t4, $t5, star_up_print_star

    # Interior: print space
    li   $v0, 4
    la   $a0, space
    syscall
    j    star_up_star_next

star_up_print_all:
star_up_print_star:
    li   $v0, 4
    la   $a0, star
    syscall

star_up_star_next:
    addi $t4, $t4, 1
    j    star_up_stars
star_up_stars_done:

    li   $v0, 4
    la   $a0, newline
    syscall

    addi $s0, $s0, 1
    j    star_upper_loop

star_lower_start:
    # Lower half: i = N-1 down to 1
    sub  $s0, $s1, 1        # i = N-1
star_lower_loop:
    blt  $s0, 1, star_done

    # Leading spaces: N - i
    sub  $t3, $s1, $s0
    li   $t4, 0
star_lo_space:
    bge  $t4, $t3, star_lo_space_done
    li   $v0, 4
    la   $a0, space
    syscall
    addi $t4, $t4, 1
    j    star_lo_space
star_lo_space_done:

    # Stars: 2*i - 1
    mul  $t3, $s0, 2
    sub  $t3, $t3, 1
    li   $t4, 0
star_lo_stars:
    bge  $t4, $t3, star_lo_stars_done

    beq  $s0, 1, star_lo_print_all

    beqz $t4, star_lo_print_star
    sub  $t5, $t3, 1
    beq  $t4, $t5, star_lo_print_star

    li   $v0, 4
    la   $a0, space
    syscall
    j    star_lo_star_next

star_lo_print_all:
star_lo_print_star:
    li   $v0, 4
    la   $a0, star
    syscall

star_lo_star_next:
    addi $t4, $t4, 1
    j    star_lo_stars
star_lo_stars_done:

    li   $v0, 4
    la   $a0, newline
    syscall

    sub  $s0, $s0, 1
    j    star_lower_loop

star_done:
    j    exit_program

# ============================================================
exit_program:
    li   $v0, 10
    syscall
