; Store the extra breath cost for each target trail length.
; The final eight bytes define the sprint meter glyph.

breathCost .for length := 0, length <= trailMask + 1, length += 1
        debt := length < initialLength ? 0 : length-initialLength
        .byte debt > breathDebtUnit ? breathDebtUnit : debt
        .endfor
sprintGlyph .byte 0,0,$7e,$7e,$7e,$7e,0,0
