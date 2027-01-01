; Effects in ascending order of importance.
dareEffect      = 0
dareNearEffect  = 1
clockEffect     = 2
starAppearsEffect = 3
goldEffect      = 4
biteEffect      = 5
starEffect      = 6
freezeEffect    = 7
tagEffect       = 8

; Each step holds its length in ticks, the control byte, the note, the slide per tick, attack and decay,
; sustain and release. Notes are written for A minor and follow the key of the song. From 128 on the
; lower seven bits are half of a fixed frequency byte. Length zero ends the effect.
tri             = $11
saw             = $21
pulse           = $41
noise           = $81
raw             = $80
dareNotes       .char 5,tri,64,24,$08,0
                .byte 0
dareNearNotes   .char 5,tri,69,40,$08,0
                .byte 0
clockNotes      .char 1,noise-256,raw+60-256,0,$01,0
                .char 7,pulse,57,-6,$07,0
                .byte 0
appearNotes     .char 2,pulse,69,0,$05,0, 2,pulse,72,0,$05,0, 2,pulse,76,0,$05,0, 12,pulse,81,0,$09,0
                .byte 0
goldNotes       .char 1,noise-256,raw+100-256,0,$01,0
                .char 3,pulse,67,0,$06,0, 16,pulse,72,0,$0a,0
                .byte 0
biteNotes       .char 2,noise-256,raw+90-256,0,$05,0
                .char 6,saw,57,-60,$07,0
                .char 3,noise-256,raw+12-256,-20,$06,0
                .char 8,tri,33,-8,$09,0
                .byte 0
starNotes       .char 2,pulse,57,0,$07,0, 2,pulse,60,0,$07,0, 2,pulse,64,0,$07,0, 2,pulse,67,0,$07,0
                .char 2,pulse,69,0,$07,0, 2,pulse,72,0,$07,0, 2,pulse,76,0,$07,0, 24,pulse,81,0,$0b,0
                .byte 0
freezeNotes     .char 6,saw,57,-3,$08,0, 6,saw,55,-3,$08,0, 6,saw,52,-3,$08,0, 6,saw,48,-3,$08,0, 20,saw,45,-5,$0b,0
                .byte 0
        ; The blow of a catch. The jingle sings after it.
tagNotes        .char 3,noise-256,raw+110-256,-120,$07,0
                .char 6,saw,69,-120,$08,0
                .byte 0
effectTable     := [dareNotes, dareNearNotes, clockNotes, appearNotes, goldNotes, biteNotes, starNotes, freezeNotes, tagNotes]
effectLow       .byte <effectTable
effectHigh      .byte >effectTable

; The jingles at the end of a turn, from music/jingles.sidsource.yaml.
wonJingle       = 0                           ; Player 1 has caught player 2.
caughtJingle    = 1                           ; Player 2 has caught player 1.
passedJingle    = 2                           ; The runner got away.
slowJingle      = 3                           ; The rival got away.
jingleBar       = 80                          ; Ticks of the first of the two bars.
                .include "../build/jingles.asm"

; What the first and second voice of the second chip add, in semitones.
effectLayerOne  .char -12,-12,-12,-12,-12,-12,-12,-12,-12
effectLayerTwo  .char 7,7,0,7,7,-5,7,-5,0
