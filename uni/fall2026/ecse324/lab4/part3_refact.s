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

BOARD_WIDTH = 16
BOARD_HEIGHT = 12

KEY_W = 0x1d
KEY_A = 0x1c
KEY_S = 0x1b
KEY_D = 0x23
KEY_N = 0x1b
KEY_SPACE = 0x29

KEY_BREAK = 0xf0



GoLBoard:
     // x 0 1 2 3 4 5 6 7 8 9 a b c d e f y
    .word 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 // 0
    .word 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 // 1
    .word 0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0 // 2
    .word 0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0 // 3
    .word 0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0 // 4
    .word 0,0,0,0,0,0,0,1,1,1,1,1,0,0,0,0 // 5
    .word 0,0,0,0,1,1,1,1,1,0,0,0,0,0,0,0 // 6
    .word 0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0 // 7
    .word 0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0 // 8
    .word 0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0 // 9
    .word 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 // a
    .word 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 // b

cursor_pos: .word 0, 0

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

// ------------------------------------------------
// part 3 the game of life


// draws a vertical line at x from y1 to y2 with color c
// draw_vertical_line(A1 = x, A2 = y1, A3 = y2, A4 = c)
draw_vertical_line:
    PUSH {V1-V4, LR}

    MOV V1, A1 // V1 = x
    MOV V2, A2 // V2 = y1
    MOV V3, A3 // V3 = y2
    MOV V4, A4 // V4 = c

draw_vertical_line_loop:
    CMP V2, V3
    BGE draw_vertical_line_done

    // get pixel loc
    MOV A1, V1
    MOV A2, V2
    BL get_pixel_loc

    // write color
    STRH V4, [A1]

    ADD V2, V2, #1
    B draw_vertical_line_loop

draw_vertical_line_done:
    POP {V1-V4, PC}

// draws a horizontal line at y from x1 to x2 with color c
// draw_vertical_line(A1 = y, A2 = x1, A3 = x2, A4 = c)
draw_horizontal_line:
    PUSH {V1-V4, LR}

    MOV V1, A1 // V1 = y
    MOV V2, A2 // V2 = x1
    MOV V3, A3 // V3 = x2
    MOV V4, A4 // V4 = c

draw_horizontal_line_loop:
    CMP V2, V3
    BGE draw_horizontal_line_done

    // get pixel loc
    MOV A1, V2
    MOV A2, V1
    BL get_pixel_loc

    // write color
    STRH V4, [A1]

    ADD V2, V2, #1
    B draw_horizontal_line_loop

draw_horizontal_line_done:
    POP {V1-V4, PC}

// draws a line from [x1, y1) to [x2, y2) with color c
// VGA_draw_point_ASM(A1 = [x1, y1), A2 = [x2, y2), A3 = color c)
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
    MOV A4, A3 // A4 = color
    LDR A3, [A2, #4] // A3 = y2
    LDR A2, [A1, #4] // A2 = y1
    MOV A1, V1 // A1 = x

    BL draw_vertical_line
    B VGA_draw_line_ASM_done

VGA_draw_line_ASM_horizontal:
    MOV A4, A3 // A4 = color
    LDR A3, [A2] // A3 = x2
    LDR A2, [A1] // A2 = x1
    MOV A1, V1 // A1 = y

    BL draw_horizontal_line
    B VGA_draw_line_ASM_done

VGA_draw_line_ASM_done:
    POP {V1, V2, PC}

// draws the 16 x 12 grid
// A1: color c
GoL_draw_grid_ASM:
    PUSH {V1-V3, LR}

    MOV V2, A1 // V2 = color c
    MOV V3, #PIXEL_SQUARE_SIZE // V3 = square size 

GoL_draw_grid_ASM_vertical_lines:
    MOV V1, #0 // V1 = index
GoL_draw_grid_ASM_vertical_lines_loop:
    CMP V1, #15
    BGE GoL_draw_grid_ASM_horizontal_lines

    // draw the vertical line
    MOV A1, V1
    ADD A1, A1, #1
    MUL A1, A1, V3
    MOV A2, #0
    MOV A3, #PIXEL_GRID_HEIGHT
    MOV A4, V2

    BL draw_vertical_line

    // next iteration
    ADD V1, V1, #1
    B GoL_draw_grid_ASM_vertical_lines_loop

GoL_draw_grid_ASM_horizontal_lines:
    MOV V1, #0 // V1 = index
GoL_draw_grid_ASM_horizontal_lines_loop:
    CMP V1, #11
    BGE GoL_draw_grid_ASM_done

    // draw the horizontal line
    MOV A1, V1
    ADD A1, A1, #1
    MUL A1, A1, V3
    MOV A2, #0
    MOV A3, #PIXEL_GRID_WIDTH
    MOV A4, V2

    BL draw_horizontal_line

    // next iteration
    ADD V1, V1, #1
    B GoL_draw_grid_ASM_horizontal_lines_loop

GoL_draw_grid_ASM_done:
    POP {V1-V3, PC}

// draws and fills a rectangle from [x1, y1) to [x2, y2) with color c
// VGA_draw_rect_ASM(A1 = [x1, y1), A2 = [x2, y2), A3 = color c)
VGA_draw_rect_ASM:
    PUSH {V1-V5, LR}

    LDR V1, [A1] // V1 = x1
    LDR V2, [A1, #4] // V2 = y1
    LDR V3, [A2] // V3 = x2
    LDR V4, [A2, #4] // V4 = y2

    MOV V5, A3 // V5 = color c
    
    // draw a bunch of lines to fill the rect
VGA_draw_rect_ASM_loop:
    CMP V1, V3
    BGE VGA_draw_rect_ASM_done

    // draw a vertical line
    MOV A1, V1
    MOV A2, V2
    MOV A3, V4
    MOV A4, V5
    BL draw_vertical_line

    ADD V1, V1, #1
    B VGA_draw_rect_ASM_loop

VGA_draw_rect_ASM_done:
    POP {V1-V5, PC}

// fills the area of grid location (x, y) with color c
// GoL_fill_gridxy_ASM(A1 = x, A2 = y, A3 = c)
GoL_fill_gridxy_ASM:
    PUSH {V1-V2, LR}

    MOV A4, #PIXEL_SQUARE_SIZE // A4 = square size

    MOV V1, A1 // V1 = x
    MOV V2, A2 // V2 = y

    // push (x1, y1) onto stack
    MUL V1, V1, A4 // V1 = x1 (actual size)
    MUL V2, V2, A4 // V2 = y1 (actual size)
    PUSH {V1, V2}
    MOV A1, SP

    // push (x2, y2) onto stack
    ADD V1, V1, #21 // 21 so that it also draws on the line
    ADD V2, V2, #21
    PUSH {V1, V2}
    MOV A2, SP

    // draw rect
    BL VGA_draw_rect_ASM

    // clear used stack
    ADD SP, SP, #16
    POP {V1-V2, PC}

// gets the cell value at GoLBoard[x][y]
// A1: x
// A2: y
// returns A1: the value (0 or 1), or 0 if out of bounds
get_cell:
    PUSH {LR}
    MOV A3, #0

    // check 0 <= x < 16
    CMP A1, #0 // x < 0
    BLT get_cell_done

    CMP A1, #BOARD_WIDTH // x >= width
    BGE get_cell_done

    // check 0 <= y < 11
    CMP A2, #0 // y < 0
    BLT get_cell_done

    CMP A2, #BOARD_HEIGHT // y >= width
    BGE get_cell_done

    // the proper offset
    MOV A4, #BOARD_WIDTH 
    MUL A2, A2, A4 // multiply y by 16
    ADD A1, A1, A2 

    LDR A2, =GoLBoard
    LSL A1, A1, #2 // shfit left to get word
    LDR A3, [A2, A1] // store value in A3

get_cell_done:
    MOV A1, A3
    POP {PC}

// sets the cell value at GoLBoard[x][y]
// A1: x
// A2: y
// A3: value (0 or 1)
set_cell:
    PUSH {LR}

    // check 0 <= x < 16
    CMP A1, #0 // x < 0
    BLT get_cell_done

    CMP A1, #BOARD_WIDTH // x >= width
    BGE get_cell_done

    // check 0 <= y < 11
    CMP A2, #0 // y < 0
    BLT get_cell_done

    CMP A2, #BOARD_HEIGHT // y >= width
    BGE get_cell_done

    // the proper offset
    MOV A4, #BOARD_WIDTH 
    MUL A2, A2, A4 // multiply y by 16
    ADD A1, A1, A2 

    LDR A2, =GoLBoard
    LSL A1, A1, #2 // shfit left to get word
    STR A3, [A2, A1] // store value of A3

set_cell_done:
    POP {PC}

// toggles the cell at (x, y)
// A1: x
// A2: y
toggle_cell:
    PUSH {V1-V2, LR}

    MOV V1, A1
    MOV V2, A2

    BL get_cell
    EOR A1, A1, #1 // toggle 0 and 1

    MOV A3, A1
    MOV A1, V1
    MOV A2, V2
    BL set_cell

    POP {V1-V2, PC}

// fills grid location at (x, y) if GoLBoard[x][y] == 1 with color c
// A1: c
GoL_draw_board_ASM:
    PUSH {V1-V3, LR}

    MOV V3, A1 // V3 = color c
    MOV V1, #0 // V1 = outer index

GoL_draw_board_ASM_outer_loop:
    CMP V1, #BOARD_WIDTH
    BGE GoL_draw_board_ASM_done

    MOV V2, #0 // V2 = inner index

GoL_draw_board_ASM_inner_loop:
    CMP V2, #BOARD_HEIGHT
    BGE GoL_draw_board_ASM_inner_loop_done

    // get cell
    MOV A1, V1 // A1 = x
    MOV A2, V2 // A2 = y
    BL get_cell

    CMP A1, #1
    BNE GoL_draw_board_ASM_inner_loop_next

    // draw cell at x, y
    MOV A1, V1 // A1 = x
    MOV A2, V2 // A2 = y
    MOV A3, V3 // A3 = color c
    BL GoL_fill_gridxy_ASM

GoL_draw_board_ASM_inner_loop_next:
    ADD V2, V2, #1
    B GoL_draw_board_ASM_inner_loop

GoL_draw_board_ASM_inner_loop_done:
    ADD V1, V1, #1
    B GoL_draw_board_ASM_outer_loop

GoL_draw_board_ASM_done:
    POP {V1-V3, PC}

    
// renders the pixel buffer
// render_pixel(A1 = cursor x, A2 = cursor y)
render_pixel:
    PUSH {V1-V2, LR}

    MOV V1, A1
    MOV V2, A2

    BL VGA_clear_pixelbuff_ASM

    LDR A1, =0x7BEF // some gray color
    BL GoL_draw_grid_ASM

    LDR A1, =0xFFFF // white
    BL GoL_draw_board_ASM

    // draw cursor
    LDR A3, =0x07E0 // green
    MOV A1, V1
    MOV A2, V2
    BL GoL_fill_gridxy_ASM

    POP {V1-V2, PC}

_start:
    BL VGA_clear_charbuff_ASM

    MOV V1, #0 // V1 = cursor x
    MOV V2, #0 // V2 = cursor y

    MOV V3, #0 // V3 = key input addr
    PUSH {V3}
    MOV V3, SP

    MOV V4, #0 // did read break char, if so skip the next char
    
    MOV A1, V1
    MOV A2, V2
    BL render_pixel

main_loop:

handle_key:
    // handle_keys
    MOV A1, V3
    BL read_PS2_data_ASM
    CMP A1, #0
    BEQ handle_key_after

    LDR A1, [V3] // A1 is the key

    CMP A1, #KEY_BREAK
    BEQ handle_key_break

    CMP V4, #1
    BEQ handle_key_clear_break // skip if previous was break key

    CMP A1, #KEY_W
    SUBEQ V2, V2, #1
    BEQ handle_key_post

    CMP A1, #KEY_A
    SUBEQ V1, V1, #1
    BEQ handle_key_post

    CMP A1, #KEY_S
    ADDEQ V2, V2, #1
    BEQ handle_key_post

    CMP A1, #KEY_D
    ADDEQ V1, V1, #1
    BEQ handle_key_post

    // toggle current square
    CMP A1, #KEY_SPACE
    BNE handle_key_after

    MOV A1, V1
    MOV A2, V2
    BL toggle_cell

handle_key_post:
    CMP V1, #0
    MOVLT V1, #0
    CMP V1, #15
    MOVGT V1, #15

    CMP V2, #0
    MOVLT V2, #0
    CMP V2, #11
    MOVGT V2, #11

    MOV A1, V1
    MOV A2, V2
    BL render_pixel

handle_key_clear_break:
    MOV V4, #0 // clear the key break

    B handle_key_after

handle_key_break:
    MOV V4, #1

handle_key_after:

    B main_loop

end:
    B end
