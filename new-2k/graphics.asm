; Place the generated 2K sprite data at the load address.
; Four heads, three body sprites and the opponent ring precede the contact table.

spriteGraphics .binary "../build/sprites-2k.bin"

headContactLimits = spriteGraphics+8*64
headContactRows = 21
