.global _start

.data

PIXEL_BUF = 0xc8000000
PIXEL_GRID_WIDTH = 320
PIXEL_GRID_HEIGHT = 240

CHAR_BUF = 0xc9000000
CHAR_GRID_WIDTH = 80
CHAR_GRID_HEIGHT = 60

.text

PIXEL_GRID_SIZE:
    .word 0, PIXEL_GRID_WIDTH, 0, PIXEL_GRID_HEIGHT

CHAR_GRID_SIZE:
    .word 0, CHAR_GRID_WIDTH, 0, CHAR_GRID_HEIGHT


// A1 = A3 | A1 | A2
offset_loc:
    ORR A3, A3, A2
    ORR A1, A3, A1 
    BX LR

// A1 = A2 <= A1 < A3
in_range:
    MOV A4, #1 // true 

    CMP A2, A1 // if A2 > A1 then false
    MOVGT A4, #0

    CMP A1, A3 // if A1 >= A3 then false 
    MOVGE A4, #0

    MOV A1, A4
    BX LR

// check that A1 is in the range given by the range at addr A2
// A1: number
// A2: addr to the range
// returns
// A1: true or false
in_range_with_loc:
    PUSH {LR}

    LDR A3, [A2, #4] // A2[1]
    LDR A2, [A2] // A2[0]

    BL in_range
    POP {PC}

// check that A1 and A2 is within the range of A3
// A1: x
// A2: y
// A3: addr of the range for x and y
// returns A1: true or false
in_range_coord:
    PUSH {V1, V2, V3, LR}

    MOV V1, A1 // x
    MOV V2, A2 // y
    MOV V3, A3 // addr of the range

    MOV A2, V3
    BL in_range_with_loc // check x
    CMP A1, #0
    BEQ in_range_coord_done

    MOV A1, V2
    MOV A2, V3
    ADD A2, A2, #8 // 2 words after
    BL in_range_with_loc // check y

in_range_coord_done:
    POP {V1, V2, V3, PC}


// gets the location stored at (x, y) with a success flag
// e.g. 0 <= x < 320 && 0 <= y < 240
//
// A1: x
// A2: y
// A3: x y bounds addr
// A4: location handler addr
// returns
// A1: location with x and y
// A2: success flag (0 false or 1 true)
get_loc_opt:
    PUSH {V1, V2, V4, LR}

    MOV V1, A1 // x
    MOV V2, A2 // y
    MOV V4, A4 // handler

    BL in_range_coord
    CMP A1, #0 // stop if bounds not satisfied
    MOVEQ A2, #0
    BEQ get_loc_opt_done

    // invoke the handler with x y coords
    MOV A1, V1
    MOV A2, V2
    BLX V4

    MOV A2, #1 // indicate success

get_loc_opt_done:
    POP {V1, V2, V4, PC}


// the pixel location handler
// 
// A1: x
// A2: y
// returns
// A1: PIXEL_BUF | (y << 10) | (x << 1)
pixel_loc_handler:
    PUSH {LR}

    LSL A1, A1, #1 // x = x << 1
    LSL A2, A2, #10 // y = y << 10
    LDR A3, =PIXEL_BUF

    BL offset_loc
    POP {PC}

// get the pixel location stored at (x, y)
// A1: x
// A2: y
// returns
// A1: addr of the pixel
// A2: success flag
get_pixel_at_loc:
    PUSH {LR}

    LDR A3, =PIXEL_GRID_SIZE
    LDR A4, =pixel_loc_handler

    BL get_loc_opt

    POP {PC}

// the character location handler
// 
// A1: x
// A2: y
// returns
// A1: CHAR | (y << 7) | x
char_loc_handler:
    PUSH {LR}

    LSL A2, A2, #7 // y = y << 7
    LDR A3, =CHAR_BUF

    BL offset_loc
    POP {PC}

// gets the char location stored at (x, y)
// A1: x
// A2: y
// returns
// A1: addr of the char
// A2: success flag
get_char_at_loc:
    PUSH {LR}

    LDR A3, =CHAR_GRID_SIZE
    LDR A4, =char_loc_handler

    BL get_loc_opt

    POP {PC}

// higher function subroutine that iterate through everything
// A1: word array
// A2: length (total number of elements)
// A3: handler, takes in addr at index i (el_addr, index) -> unit
iter:
    PUSH {V1, V2, V3, V4, LR}

    MOV V1, A1 // addr of array
    MOV V2, A2 // length
    MOV V3, A3 // handler
    MOV V4, #0 // index

iter_loop:
    CMP V4, V2
    BGE iter_done // is it the end of the loop

    MOV A1, V1
    MOV A2, V4

    BLX V3

    ADD V4, V4, #1 // increase index
    ADD V1, V1, #4 // next word

    B iter_loop
    
iter_done:
    POP {V1, V2, V3, V4, PC}

// higher function to invoke a handler for i in range A1 .. A2
// A1: start
// A2: end (exclusive)
// A3: handler: (index) -> unit
for:
    PUSH {V1-V3, LR}

    MOV V1, A1 // start
    MOV V2, A2 // end
    MOV V3, A3 // handler

for_loop:
    CMP V1, V2
    BGE for_done

    MOV A1, V1
    BLX V3

    ADD V1, V1, #1
    B for_loop

for_done:
    POP {V1-V3, PC}

// for loop with an inner for loop
// A1: outer loop range [start, end) address
// A2: inner loop range [start, end) address
// A3: handler: (i, j) -> unit
for_2:
    PUSH {V1-V6, LR}

    LDR V1, [A1] // outer start
    LDR V2, [A1, #4] // outer end

    LDR V3, [A2] // inner start
    LDR V4, [A2, #4] // inner end

    MOV V6, A3 // handler

for_2_outer_loop:
    CMP V1, V2
    BGE for_2_done

    MOV V5, V3 // inner loop index
for_2_inner_loop:
    CMP V5, V4
    BGE for_2_inner_loop_done

    MOV A1, V1
    MOV A2, V5
    BLX V6

    ADD V5, V5, #1
    B for_2_inner_loop

for_2_inner_loop_done:
    ADD V1, V1, #1
    B for_2_outer_loop

for_2_done:

    POP {V1-V6, PC}

// draws a point at the spcified (x, y) coordinate
// VGA_draw_point_ASM (A1 = x, A2 = y, A3 = color)
VGA_draw_point_ASM:
    PUSH {V1, LR}
    MOV V1, A3 // V1 = color

    BL get_pixel_at_loc

    CMP A2, #0 // check that it was successful
    BEQ VGA_draw_point_ASM_done

    STRH V1, [A1]

VGA_draw_point_ASM_done:
    POP {V1, PC}

// clears the point at (x, y)    
// A1: x
// A2: y
VGA_clear_pixelbuff_ASM_handler:
    PUSH {LR}

    BL pixel_loc_handler // call loc handler without bound check

    MOV A3, #0 // clear that point
    STRH A3, [A1] // clear that point

    POP {PC}

// clears everything in the array
VGA_clear_pixelbuff_ASM:
    PUSH {LR}

    LDR A1, =PIXEL_GRID_SIZE
    ADD A2, A1, #8
    LDR A3, =VGA_clear_pixelbuff_ASM_handler

    BL for_2    

    POP {PC}

// writes the char to (x, y)
// VGA_write_char_ASM(A1 = x, A2 = y, A3 = char)
VGA_write_char_ASM:    
    PUSH {V1, LR}
    MOV V1, A3 // V1 = char

    BL get_char_at_loc

    CMP A2, #0 // check that it was successful
    BEQ VGA_write_char_ASM_done

    STRB V1, [A1]

VGA_write_char_ASM_done:
    POP {V1, PC}


// clears the char at (x, y)    
// A1: x
// A2: y
VGA_clear_charbuff_ASM_handler:
    PUSH {LR}

    BL char_loc_handler // returns location without bound check

    MOV A3, #0 // clear that point
    STRB A3, [A1] // clear that point
    
    POP {PC}

// clears everything in the char array
VGA_clear_charbuff_ASM:
    PUSH {LR}

    LDR A1, =CHAR_GRID_SIZE
    ADD A2, A1, #8
    LDR A3, =VGA_clear_charbuff_ASM_handler

    BL for_2    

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
