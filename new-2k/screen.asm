; Map game positions to screen and colour RAM cells.

; Convert game coordinates to screen cells and update the opponent marker.
; Only one row per half is refreshed each frame, leaving a fading glow.

; Convert game coordinates to upper-half screen coordinates.
; In: target X and Y. Out: X character row, Y column.
; Clobbers: A, X, Y.
positionToCell  lda targetY                  ; tx, ty to row X, column Y
                sec
                sbc #screenOriginY
                lsr
                lsr
                lsr
                tax
                lda targetX
                sec
                sbc #screenOriginX
                lsr
                lsr
                tay
                rts

; Set screen and colour RAM row pointers using KERNAL tables.
; In: X character row. Out: both row pointers.
; Clobbers: A.
pointToScreenRow
                lda kernalRowLow,x            ; address of row X
                sta screenPointer
                sta colourPointer
                lda kernalRowHigh,x
                and #3
                ora #>screenRam
                sta screenPointer+1
                eor #((>screenRam) ^ (>colourRam))
                sta colourPointer+1
                rts

; Sparse dots give the field a quiet background without scrolling it.
makeGridGlyphs  ldx #15
                lda #0
-               sta characterRam+8*gridGlyph,x
                dex
                bpl -
                lda #$11
                sta characterRam+8*gridGlyph+3
                sta characterRam+8*gridGlyph+11
                rts
