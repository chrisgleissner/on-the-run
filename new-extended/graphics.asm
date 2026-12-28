; Load the sprite asset and expose the head silhouette columns.
; The binary starts at the game load address and precedes the entry point.

spriteGraphics .binary "../build/sprites-extended.bin"
headOutlineLeft = spriteGraphics+3*64
headOutlineRight = headOutlineLeft+21
