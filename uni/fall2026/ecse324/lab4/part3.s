.global _start

.data

PIXEL_BUF = 0xc8000000
PIXEL_GRID_WIDTH = 320
PIXEL_GRID_HEIGHT = 240
PIXEL_SQUARE_SIZE = 20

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
    

// higher function to invoke a handler for i in range A1 .. A2
// A1: start
// A2: end (exclusive)
// A3: handler: (index, ctx) -> unit
// A4: capture ctx
for:
    PUSH {V1-V4, LR}

    MOV V1, A1 // start
    MOV V2, A2 // end
    MOV V3, A3 // handler
    MOV V4, A4 // capture context

for_loop:
    CMP V1, V2
    BGE for_done

    MOV A1, V1
    MOV A2, V4
    BLX V3

    ADD V1, V1, #1
    B for_loop

for_done:
    POP {V1-V4, PC}

// for loop with an inner for loop
// A1: outer loop range [start, end) address
// A2: inner loop range [start, end) address
// A3: handler: (i, j, ctx) -> unit
// A4: capture ctx
for_2:
    PUSH {V1-V7, LR}

    LDR V1, [A1] // outer start
    LDR V2, [A1, #4] // outer end

    LDR V3, [A2] // inner start
    LDR V4, [A2, #4] // inner end

    MOV V6, A3 // handler
    MOV V7, A4 // capture ctx

for_2_outer_loop:
    CMP V1, V2
    BGE for_2_done

    MOV V5, V3 // inner loop index
for_2_inner_loop:
    CMP V5, V4
    BGE for_2_inner_loop_done

    MOV A1, V1
    MOV A2, V5
    MOV A3, V7
    BLX V6

    ADD V5, V5, #1
    B for_2_inner_loop

for_2_inner_loop_done:
    ADD V1, V1, #1
    B for_2_outer_loop

for_2_done:

    POP {V1-V7, PC}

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

// ----------------------------------------------
// part3 game of life

// body of the for loop for drawing a horizontal line
// A1: current x position
// A2: capture ctx
draw_horiontal_line_handler:
    PUSH {V1, LR}

    MOV V1, A2
    LDR A2, [V1] // the y position

    BL pixel_loc_handler 

    LDR A2, [V1, #4]
    STRH A2, [A1] // write the color to the point addr

    POP {V1, PC}

// draws a horizontal line at A1 y coordinate
// A1: y coordinate
// A2: color c
// A3: start x
// A4: end x
draw_horitontal_line:
    PUSH {LR}

    LDR A4, =line_ctx
    STR A1, [A4] // store the line at y in line context
    STR A2, [A4, #4] // store the color next

    MOV A1, A3 // start from A3
    LDR A2, A4 // end at A4
    LDR A3, =draw_horiontal_line_handler
    
    BL for

    POP {PC}

    
// body of the for loop for drawing a vertical line
// A1: current y position
// A2: capture ctx
draw_vertical_line_handler:
    PUSH {V1, LR}

    MOV V1, A2

    MOV A2, A1 // A2 is the y position
    LDR A1, [V1] // the x position

    BL pixel_loc_handler 

    LDR A2, [V1, #4]
    STRH A2, [A1] // write the color to the point addr

    POP {V1, PC}

// draws a vertical line at A1 y coordinate
// A1: x coordinate
// A2: color c
// A3: start y
// A4: end y
draw_vertical_line:
    PUSH {LR}

    LDR A4, =line_ctx
    STR A1, [A4] // store the line at x in line context
    STR A2, [A4, #4] // store the color next

    MOV A1, A3 // start from A3
    LDR A2, A4 // end at A4
    LDR A3, =draw_horiontal_line_handler
    
    BL for

    POP {PC}

// draws a line from (x1, y1) to (x2, y2) with color c
// VGA_draw_point_ASM(A1 = [x1, y1], A2 = [x2, y2], A3 = color c)
VGA_draw_line_ASM:
    PUSH {V1, V2, LR}

    // compare x
    LDR V1, [A1]
    LDR V2, [A2]

    CMP V1, V2
    BEQ VGA_draw_line_ASM_vertical

    // compare y
    LDR V1, [A1, #4]
    LDR V2, [A2, #4]

    CMP V1, V2
    BEQ VGA_draw_line_ASM_horizontal

    B VGA_draw_line_ASM_done

VGA_draw_line_ASM_vertical:
    LDR A4, [A2, #4] // A4 = y2
    MOV A2, A3 // A2 = color
    LDR A3, [A1, #4] // A3 = y1
    MOV A1, V1 // A1 = x

    BL draw_vertical_line
    B VGA_draw_line_ASM_done

VGA_draw_line_ASM_horizontal:
    LDR A4, [A2] // A4 = x2
    MOV A2, A3 // A2 = color
    LDR A3, [A1] // A3 = x1
    MOV A1, V1 // A1 = y

    BL draw_horizontal_line
    B VGA_draw_line_ASM_done

VGA_draw_line_ASM_done:
    POP {V1, V2, PC}


// draw the (i - 1) th vertical line (index i)
// A1: (i - 1) th vertical line
GoL_draw_grid_ASM_verticals_handler:
    PUSH {V1, V2, LR}

    MUL A1, A1, #PIXEL_SQUARE_SIZE // A1 is the x position

    MOV A2, #0
    LDR A3, =PIXEL_GRID_HEIGHT

    PUSH {A1, A2} // push (x1, y1)
    MOV V1, SP // V1 = current stack pointer
    
    PUSH {A1, A3} // push (x2, y2)
    MOV V2, SP // V1 = current stack pointer

    BL VGA_draw_line_ASM

    ADD SP, SP, #16 // clear the previous stack

    POP {V1, V2, PC}

// draw the (i - 1) th horizontal line (index i)
// A1: (i - 1) th horizontal line
GoL_draw_grid_ASM_horizontals_handler:
    PUSH {V1, V2, LR}

    MUL A2, A1, #PIXEL_SQUARE_SIZE // A2 is the y position

    MOV A1, #0
    PUSH {A1, A2} // push (x1, y1)
    MOV V1, SP // V1 = current stack pointer
    
    LDR A1, =PIXEL_GRID_WIDTH
    PUSH {A1, A2} // push (x2, y2)
    MOV V2, SP // V1 = current stack pointer

    BL VGA_draw_line_ASM

    ADD SP, SP, #16 // clear the previous stack

    POP {V1, V2, PC}

// draws the grid with color c
// A1: color c
GoL_draw_grid_ASM:
    PUSH {V1, LR}

    MOV V1, A1

    // draw 16 vertical lines
    MOV A1, #0
    MOV A2, #16
    LDR A3, =GoL_draw_grid_ASM_verticals_handler

    // draw 12 horizontal lines

    POP {V1, PC}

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
