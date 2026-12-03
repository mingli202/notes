.global _start

.data

PIXEL_BUF = 0xc8000000
PIXEL_GRID_WIDTH = 320
PIXEL_GRID_HEIGHT = 240

CHAR_BUF = 0xc9000000
CHAR_GRID_WIDTH = 80
CHAR_GRID_HEIGHT = 60

PS2_DATA_REG = 0xff200100

.text

// get the pixel addr at (x, y) without bounds check
// 
// A1: x
// A2: y
// returns
// A1: PIXEL_BUF | (y << 10) | (x << 1)
get_pixel_loc:
    LSL A1, A1, #1 // x = x << 1
    LSL A2, A2, #10 // y = y << 10
    LDR A3, =PIXEL_BUF

    // A1 = A3 | A1 | A2
    ORR A3, A3, A2
    ORR A1, A3, A1 

    BX LR

// get the character addr at (x, y) without bounds check
// 
// A1: x
// A2: y
// returns
// A1: CHAR | (y << 7) | x
get_char_loc:
    LSL A2, A2, #7 // y = y << 7
    LDR A3, =CHAR_BUF

    // A1 = A3 | A1 | A2
    ORR A3, A3, A2
    ORR A1, A3, A1 
    BX LR


// draws a point at the spcified (x, y) coordinate
// VGA_draw_point_ASM (A1 = x, A2 = y, A3 = color)
VGA_draw_point_ASM:
    PUSH {V1, LR}
    MOV V1, A3 // V1 = color

    // check bounds for x
    CMP A1, #0 // y < 0
    BLT VGA_draw_point_ASM_done

    CMP A1, #PIXEL_GRID_WIDTH // x > grid width
    BGE VGA_draw_point_ASM_done

    // check bounds for y
    CMP A2, #0 // x < 0
    BLT VGA_draw_point_ASM_done

    CMP A2, #PIXEL_GRID_HEIGHT // y > grid width
    BGE VGA_draw_point_ASM_done

    // get location
    BL get_pixel_loc

    STRH V1, [A1]

VGA_draw_point_ASM_done:
    POP {V1, PC}

// clears everything in the pixel buffer
VGA_clear_pixelbuff_ASM:
    PUSH {V1, V2, LR}

    MOV V1, #0 // V1 = outer index

VGA_clear_pixelbuff_ASM_outer_loop:
    CMP V1, #PIXEL_GRID_WIDTH
    BGE VGA_clear_pixelbuff_ASM_done

    MOV V2, #0 // V2 = inner index

VGA_clear_pixelbuff_ASM_inner_loop:
    CMP V2, #PIXEL_GRID_HEIGHT
    BGE VGA_clear_pixelbuff_ASM_inner_loop_done

    // get location
    MOV A1, V1 // A1 = x
    MOV A2, V2 // A2 = y
    BL get_pixel_loc

    // clear pixel at addr
    MOV A2, #0
    STRH A2, [A1]

    ADD V2, V2, #1
    B VGA_clear_pixelbuff_ASM_inner_loop

VGA_clear_pixelbuff_ASM_inner_loop_done:
    ADD V1, V1, #1
    B VGA_clear_pixelbuff_ASM_outer_loop

VGA_clear_pixelbuff_ASM_done:
    POP {V1, V2, PC}

// writes the char to (x, y)
// VGA_write_char_ASM(A1 = x, A2 = y, A3 = char)
VGA_write_char_ASM:
    PUSH {V1, LR}
    MOV V1, A3 // V1 = char

    // check bounds for x
    CMP A1, #0 // x < 0
    BLT VGA_write_char_ASM_done

    CMP A1, #CHAR_GRID_WIDTH // x > grid width
    BGE VGA_write_char_ASM_done

    // check bounds for y
    CMP A2, #0 // y < 0
    BLT VGA_write_char_ASM_done

    CMP A2, #CHAR_GRID_HEIGHT // y > grid width
    BGE VGA_write_char_ASM_done

    // get location
    BL get_char_loc

    STRB V1, [A1]
VGA_write_char_ASM_done:
    POP {V1, PC}


// clears everything in the char buffer
VGA_clear_charbuff_ASM:
    PUSH {V1, V2, LR}

    MOV V1, #0 // V1 = outer index

VGA_clear_charbuff_ASM_outer_loop:
    CMP V1, #CHAR_GRID_WIDTH
    BGE VGA_clear_charbuff_ASM_done

    MOV V2, #0 // V2 = inner index

VGA_clear_charbuff_ASM_inner_loop:
    CMP V2, #CHAR_GRID_HEIGHT
    BGE VGA_clear_charbuff_ASM_inner_loop_done

    // get location
    MOV A1, V1 // A1 = x
    MOV A2, V2 // A2 = y
    BL get_char_loc

    // clear char at addr
    MOV A2, #0
    STRB A2, [A1]

    ADD V2, V2, #1
    B VGA_clear_charbuff_ASM_inner_loop

VGA_clear_charbuff_ASM_inner_loop_done:
    ADD V1, V1, #1
    B VGA_clear_charbuff_ASM_outer_loop

VGA_clear_charbuff_ASM_done:
    POP {V1, V2, PC}

// ---------------------------------------------------
// part2


// read the keyboard data and if it's new store it in A1
// A1: char *data
// returns
// A1: whether RVALID was set to 1
read_PS2_data_ASM:
    PUSH {LR}

    // read everything at once
    LDR A2, =PS2_DATA_REG 
    LDR A2, [A2] // read the bits
    
    // gets the RVALID bit
    // RVALID = (*(volatile int *)0xff200100) >> 15) & 0x1 
    LSR A3, A2, #15
    AND A3, A3, #1
    CMP A3, #0 // if there is no new bit then done
    BEQ read_PS2_data_ASM_done 

    STRB A2, [A1] // store low 8 bits of the data into char *data

read_PS2_data_ASM_done:
    MOV A1, A3
    POP {PC}

_start:
        bl      input_loop
end:
        b       end

write_hex_digit:
        push    {r4, lr}
        cmp     r2, #9
        addhi   r2, r2, #55
        addls   r2, r2, #48
        and     r2, r2, #255
        bl      VGA_write_char_ASM
        pop     {r4, pc}
write_byte:
        push    {r4, r5, r6, lr}
        mov     r5, r0
        mov     r6, r1
        mov     r4, r2
        lsr     r2, r2, #4
        bl      write_hex_digit
        and     r2, r4, #15
        mov     r1, r6
        add     r0, r5, #1
        bl      write_hex_digit
        pop     {r4, r5, r6, pc}
input_loop:
        push    {r4, r5, lr}
        sub     sp, sp, #12
        bl      VGA_clear_pixelbuff_ASM
        bl      VGA_clear_charbuff_ASM
        mov     r4, #0
        mov     r5, r4
        b       .input_loop_L9
.input_loop_L13:
        ldrb    r2, [sp, #7]
        mov     r1, r4
        mov     r0, r5
        bl      write_byte
        add     r5, r5, #3
        cmp     r5, #79
        addgt   r4, r4, #1
        movgt   r5, #0
.input_loop_L8:
        cmp     r4, #59
        bgt     .input_loop_L12
.input_loop_L9:
        add     r0, sp, #7
        bl      read_PS2_data_ASM
        cmp     r0, #0
        beq     .input_loop_L8
        b       .input_loop_L13
.input_loop_L12:
        add     sp, sp, #12
        pop     {r4, r5, pc}
