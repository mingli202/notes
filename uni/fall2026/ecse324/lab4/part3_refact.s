.global _start

.data

PIXEL_BUF = 0xc8000000
PIXEL_GRID_WIDTH = 320
PIXEL_GRID_HEIGHT = 240

CHAR_BUF = 0xc9000000
CHAR_GRID_WIDTH = 80
CHAR_GRID_HEIGHT = 60

PS2_DATA_REG = 0xff200100

line_ctx:
    .word 0x0, 0x0


PIXEL_GRID_SIZE:
    .word 0, PIXEL_GRID_WIDTH, 0, PIXEL_GRID_HEIGHT

CHAR_GRID_SIZE:
    .word 0, CHAR_GRID_WIDTH, 0, CHAR_GRID_HEIGHT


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
    bl      draw_test_screen

draw_test_screen:
    push    {r4, r5, r6, r7, r8, r9, r10, lr}
    bl      VGA_clear_pixelbuff_ASM
    bl      VGA_clear_charbuff_ASM
    mov     r6, #0
    ldr     r10, .draw_test_screen_L8
    ldr     r9, .draw_test_screen_L8+4
    ldr     r8, .draw_test_screen_L8+8
    b       .draw_test_screen_L2
.draw_test_screen_L7:
    add     r6, r6, #1
    cmp     r6, #320
    beq     .draw_test_screen_L4
.draw_test_screen_L2:
    smull   r3, r7, r10, r6
    asr     r3, r6, #31
    rsb     r7, r3, r7, asr #2
    lsl     r7, r7, #5
    lsl     r5, r6, #5
    mov     r4, #0
.draw_test_screen_L3:
    smull   r3, r2, r9, r5
    add     r3, r2, r5
    asr     r2, r5, #31
    rsb     r2, r2, r3, asr #9
    orr     r2, r7, r2, lsl #11
    lsl     r3, r4, #5
    smull   r0, r1, r8, r3
    add     r1, r1, r3
    asr     r3, r3, #31
    rsb     r3, r3, r1, asr #7
    orr     r2, r2, r3
    mov     r1, r4
    mov     r0, r6
    bl      VGA_draw_point_ASM
    add     r4, r4, #1
    add     r5, r5, #32
    cmp     r4, #240
    bne     .draw_test_screen_L3
    b       .draw_test_screen_L7
.draw_test_screen_L4:
    mov     r2, #72
    mov     r1, #5
    mov     r0, #20
    bl      VGA_write_char_ASM
    mov     r2, #101
    mov     r1, #5
    mov     r0, #21
    bl      VGA_write_char_ASM
    mov     r2, #108
    mov     r1, #5
    mov     r0, #22
    bl      VGA_write_char_ASM
    mov     r2, #108
    mov     r1, #5
    mov     r0, #23
    bl      VGA_write_char_ASM
    mov     r2, #111
    mov     r1, #5
    mov     r0, #24
    bl      VGA_write_char_ASM
    mov     r2, #32
    mov     r1, #5
    mov     r0, #25
    bl      VGA_write_char_ASM
    mov     r2, #87
    mov     r1, #5
    mov     r0, #26
    bl      VGA_write_char_ASM
    mov     r2, #111
    mov     r1, #5
    mov     r0, #27
    bl      VGA_write_char_ASM
    mov     r2, #114
    mov     r1, #5
    mov     r0, #28
    bl      VGA_write_char_ASM
    mov     r2, #108
    mov     r1, #5
    mov     r0, #29
    bl      VGA_write_char_ASM
    mov     r2, #100
    mov     r1, #5
    mov     r0, #30
    bl      VGA_write_char_ASM
    mov     r2, #33
    mov     r1, #5
    mov     r0, #31
    bl      VGA_write_char_ASM
    pop     {r4, r5, r6, r7, r8, r9, r10, pc}
.draw_test_screen_L8:
    .word   1717986919
    .word   -368140053
    .word   -2004318071
