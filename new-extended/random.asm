; Generate a deterministic eight-bit pseudo-random sequence.
; Computer strategies and gold placement share the seed.

; Step the eight-bit Galois feedback shift register.
; In: nonzero random seed. Out: A and seed hold the next byte.
; Clobbers: A.
nextRandom      lda randomSeed
                asl
                bcc +
                eor #$1d
+               sta randomSeed
                rts
