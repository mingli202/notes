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


; A1 = A3 | A1 | A2
offset_loc:
    ORR A3, A3, A2
    ORR A1, A3, A1 
    BX LR

; A1 = A2 <= A1 < A3
in_range:
    MOV A4, #1 // true 

    CMP A2, A1 // if A2 > A1 then false
    MOVGT A4, #0

    CMP A1, A3 // if A1 >= A3 then false 
    MOVGE A4, #0

    MOV A1, A4
    CMP A1, #1
    BX LR

; check that A1 is in the range given by the range at addr A2
; A1: number
; A2: addr to the range
; returns
; A1: true or false
in_range_with_loc:
    PUSH {LR}

    MOV A4, A2
    LDR A2, [A2] ; A2[0]
    LDR A3, [A2, #4]; A2[1]

    BL in_range
    POP {PC}

; check that A1 and A2 is within the range of A3
; A1: x
; A2: y
; A3: addr of the range for x and y
; returns A1: true or false
in_range_coord:
    PUSH {V1, V2, V3, LR}

    MOV V1, A1 ; x
    MOV V2, A2 ; y
    MOV V3, A3 ; addr of the range

    MOV A2, V3
    BL in_range_with_loc // check x
    CMP A1 #0
    BEQ in_range_coord_done

    MOV A1, V2
    MOV A2, V3
    ADD V2, V2, #8 // 2 words after
    BL in_range_with_loc // check y

in_range_coord_done:
    POP {V1, V2, V3, PC}


; gets the location stored at (x, y) with a success flag
; 0 <= x <= 320 && 0 <= y <= 240
;
; A1: x
; A2: y
; A3: x y bounds addr
; A3: location handler addr
; returns
; A1: location with x and y
; A2: success flag (0 false or 1 true)
get_loc_opt:
    PUSH {V1, V2, V3, V4, LR}

    MOV V1, A1 ; x
    MOV V2, A2 ; y
    MOV V3, A3 ; bounds
    MOV A4, A4 ; handler

    BL in_range_coord
    CMP A1, #0 ; stop if bounds not satisfied
    BEQ get_loc_opt_done

    ; invoke the handler with x y coords
    MOV A1, V1
    MOV A2, V2
    BLX V3

    MOV A1, #1 ; indicate success

get_loc_opt_done:
    POP {V1, V2, V3, V4, PC}


; the pixel location handler
; 
; A1: x
; A2: y
; returns
; A1: PIXEL_BUF | (y << 10) | (x << 1)
pixel_loc_handler:
    PUSH {LR}

    LSL A1, A1, #1 ; x = x << 1
    LSL A2, A2, #10 ; y = y << 10
    LDR A3, =PIXEL_BUF

    BL offset_loc
    POP {PC}

; get the pixel location stored at (x, y)
; A1: x
; A2: y
; returns
; A1: addr of the pixel
; A2: success flag
get_pixel_at_loc:
    PUSH {LR}

    LDR A3, =PIXEL_GRID_SIZE
    LDR A4, =pixel_loc_handler

    BL get_loc_opt

    POP {PC}

; the character location handler
; 
; A1: x
; A2: y
; returns
; A1: CHAR | (y << 7) | x
char_loc_handler:
    PUSH {LR}

    LSL A2, A2, #7 ; y = y << 7
    LDR A3, =CHAR_BUF

    BL offset_loc
    POP {PC}

; gets the char location stored at (x, y); 
; A1: x
; A2: y
; returns
; A1: addr of the char
; A2: success flag
get_char_at_loc:
    PUSH {LR}

    LDR A3, =CHAR_GRID_SIZE
    LDR A4, =char_loc_handler

    BL get_loc_opt

    POP {PC}

; higher function subroutine that iterate through everything
; A1: word array
; A2: length (total number of elements)
; A3: handler, takes in addr at index i (el_addr, index) -> unit
iter:
    PUSH {V1, V2, V3, V4, LR}

    MOV V1, A1 ; addr of array
    MOV V2, A2 ; length
    MOV V3, A3 ; handler
    MOV V4, #0 ; index

iter_loop:
    CMP V4, V2
    BGE iter_done ; is it the end of the loop

    MOV A1, V1
    MOV A2, V4

    BXL V3

    ADD V4, V4, #1 ; increase index
    ADD V1, V1, #4 ; next word

    B iter_loop
    
iter_done:
    POP {V1, V2, V3, V4, PC}

; higher function to invoke a handler for i in range A1 .. A2
; A1: start
; A2: end (exclusive)
; A3: handler: (index) -> unit
for:
    PUSH {V1-V3, LR}

    MOV V1, A1 ; start
    MOV V2, A2 ; end
    MOV V3, A3 ; handler

for_loop:
    CMP V1, V2
    BGE for_done

    MOV A1, V1
    BXL V3

    ADD V1, V1, #1
    B for_loop

for_done:
    POP {V1-V3, PC}

; for loop with an inner for loop
; A1: outer loop range [start, end) address
; A2: inner loop range [start, end) address
; A3: handler: (i, j) -> unit
for_2:
    PUSH {V1-V6, LR}

    LDR V1, [A1] ; outer start
    LDR V2, [A1, #4] ; outer end

    LDR V3, [A2] ; inner start
    LDR V4, [A2, #4] ; inner end

    MOV V6, A3 ; handler

for_2_outer_loop:
    CMP V1, V2
    BGE for_2_done

    MOV V5, V3 ; inner loop index
for_2_inner_loop:
    CMP V5, V4
    BGE for_2_inner_loop_done

    MOV A1, V1
    MOV A2, V5
    BXL V6

    ADD V5, V5, #1
    B for_2_inner_loop

for_2_inner_loop_done:
    ADD V1, V1, #1
    B for_2_outer_loop

for_2_done:

    POP {V1-V6, PC}

; draws a point at the spcified (x, y) coordinate
; VGA_draw_point_ASM (A1 = x, A2 = y, A3 = color)
VGA_draw_point_ASM:
    PUSH {V1, LR}

    MOV V1, A3 ; V1 = color
    BL get_pixel_at_loc

    CMP A2, #0 ; check that it was successful
    BEQ VGA_draw_point_ASM_done

    STRH V1, [A1]

VGA_draw_point_ASM_done:
    POP {V1, PC}

    
; A1: x
; A2: y
VGA_clear_pixelbuff_ASM_handler:
    PUSH {LR}

    MOV A3, #0 ; clear that point
    BL VGA_draw_point_ASM

    POP {PC}

; clears everything in the array
VGA_clear_pixelbuff_ASM:
    PUSH {LR}

    LDR A1, =PIXEL_GRID_SIZE
    ADD A2, A1, #8
    LDR A3, =VGA_clear_pixelbuff_ASM_handler

    BL for_2    

    POP {PC}
    

_start:
    

