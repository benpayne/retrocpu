;============================================================================
; Data Tables for Snake Game
; File: data.s
;============================================================================
; Feature: 006-snake-game-port
; Platform: RetroCPU (M65C02 + Graphics GPU)
;
; Pre-computed lookup tables for fast game calculations:
; - row_table: VRAM address offsets for each grid row
; - direction_dx/dy: Movement deltas for each direction
;============================================================================

.setcpu "6502"

.include "constants.inc"

.export row_table
.export direction_dx, direction_dy

.segment "RODATA"

;============================================================================
; row_table - Pre-computed y*160 values for VRAM address calculation
;============================================================================
; The 4BPP framebuffer is 160x100 pixels, 80 bytes per row.
; Each game grid cell is 2x2 pixels.
; For a cell at grid position (gx, gy), the VRAM address is:
;   VRAM address = (gy * 2) * 80 + gx = gy * 160 + gx
;
; This table stores y * 160 as 16-bit little-endian values.
; 50 entries for the 80x50 grid (y = 0 to 49).
;
; Entry format: .word (y * 160)
;   y=0  -> 0
;   y=1  -> 160
;   y=2  -> 320
;   ...
;   y=49 -> 7840
;============================================================================
row_table:
    .word     0     ; y=0:  0*160 = 0
    .word   160     ; y=1:  1*160 = 160
    .word   320     ; y=2:  2*160 = 320
    .word   480     ; y=3:  3*160 = 480
    .word   640     ; y=4:  4*160 = 640
    .word   800     ; y=5:  5*160 = 800
    .word   960     ; y=6:  6*160 = 960
    .word  1120     ; y=7:  7*160 = 1120
    .word  1280     ; y=8:  8*160 = 1280
    .word  1440     ; y=9:  9*160 = 1440
    .word  1600     ; y=10: 10*160 = 1600
    .word  1760     ; y=11: 11*160 = 1760
    .word  1920     ; y=12: 12*160 = 1920
    .word  2080     ; y=13: 13*160 = 2080
    .word  2240     ; y=14: 14*160 = 2240
    .word  2400     ; y=15: 15*160 = 2400
    .word  2560     ; y=16: 16*160 = 2560
    .word  2720     ; y=17: 17*160 = 2720
    .word  2880     ; y=18: 18*160 = 2880
    .word  3040     ; y=19: 19*160 = 3040
    .word  3200     ; y=20: 20*160 = 3200
    .word  3360     ; y=21: 21*160 = 3360
    .word  3520     ; y=22: 22*160 = 3520
    .word  3680     ; y=23: 23*160 = 3680
    .word  3840     ; y=24: 24*160 = 3840
    .word  4000     ; y=25: 25*160 = 4000
    .word  4160     ; y=26: 26*160 = 4160
    .word  4320     ; y=27: 27*160 = 4320
    .word  4480     ; y=28: 28*160 = 4480
    .word  4640     ; y=29: 29*160 = 4640
    .word  4800     ; y=30: 30*160 = 4800
    .word  4960     ; y=31: 31*160 = 4960
    .word  5120     ; y=32: 32*160 = 5120
    .word  5280     ; y=33: 33*160 = 5280
    .word  5440     ; y=34: 34*160 = 5440
    .word  5600     ; y=35: 35*160 = 5600
    .word  5760     ; y=36: 36*160 = 5760
    .word  5920     ; y=37: 37*160 = 5920
    .word  6080     ; y=38: 38*160 = 6080
    .word  6240     ; y=39: 39*160 = 6240
    .word  6400     ; y=40: 40*160 = 6400
    .word  6560     ; y=41: 41*160 = 6560
    .word  6720     ; y=42: 42*160 = 6720
    .word  6880     ; y=43: 43*160 = 6880
    .word  7040     ; y=44: 44*160 = 7040
    .word  7200     ; y=45: 45*160 = 7200
    .word  7360     ; y=46: 46*160 = 7360
    .word  7520     ; y=47: 47*160 = 7520
    .word  7680     ; y=48: 48*160 = 7680
    .word  7840     ; y=49: 49*160 = 7840

;============================================================================
; direction_dx - X delta for each direction
;============================================================================
; Directions use bitmask values:
;   DIR_UP=1, DIR_RIGHT=2, DIR_DOWN=4, DIR_LEFT=8
;
; This table is indexed directly by the direction value.
; Unused indices (0, 3, 5, 6, 7) are padded with zeros.
;
; Movement deltas:
;   UP:    dx=0,  dy=-1
;   RIGHT: dx=+1, dy=0
;   DOWN:  dx=0,  dy=+1
;   LEFT:  dx=-1, dy=0
;============================================================================
direction_dx:
    .byte 0         ; index 0: unused
    .byte 0         ; index 1: DIR_UP    - dx=0
    .byte 1         ; index 2: DIR_RIGHT - dx=+1
    .byte 0         ; index 3: unused
    .byte 0         ; index 4: DIR_DOWN  - dx=0
    .byte 0         ; index 5: unused
    .byte 0         ; index 6: unused
    .byte 0         ; index 7: unused
    .byte $FF       ; index 8: DIR_LEFT  - dx=-1 (signed: $FF = -1)

;============================================================================
; direction_dy - Y delta for each direction
;============================================================================
direction_dy:
    .byte 0         ; index 0: unused
    .byte $FF       ; index 1: DIR_UP    - dy=-1 (signed: $FF = -1)
    .byte 0         ; index 2: DIR_RIGHT - dy=0
    .byte 0         ; index 3: unused
    .byte 1         ; index 4: DIR_DOWN  - dy=+1
    .byte 0         ; index 5: unused
    .byte 0         ; index 6: unused
    .byte 0         ; index 7: unused
    .byte 0         ; index 8: DIR_LEFT  - dy=0

;============================================================================
; End of data.s
;============================================================================
