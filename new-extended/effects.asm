; Effects in ascending order of importance.
dareEffect      = 0
dareNearEffect  = 1
clockEffect     = 2
starAppearsEffect = 3
levelEffect     = 4
goldEffect      = 5
biteEffect      = 6
starEffect      = 7
freezeEffect    = 8
tagEffect       = 9
triumphEffect   = 10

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
levelNotes      .char 12,noise-256,raw+3-256,100,$88,0
                .char 4,pulse,45,0,$07,0, 4,pulse,52,0,$07,0, 4,pulse,57,0,$07,0, 16,pulse,64,0,$0a,0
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
        ; The blow, the teasing chant of every playground, the chant again higher and faster, a raspberry.
tagNotes        .char 3,noise-256,raw+110-256,-120,$07,0
                .char 8,saw,69,-100,$09,0
                .char 7,pulse,67,0,$08,0, 7,pulse,67,0,$08,0, 7,pulse,64,0,$08,0, 7,pulse,69,0,$08,0
                .char 7,pulse,67,0,$08,0, 9,pulse,64,0,$09,0
                .char 4,pulse,72,0,$07,0, 4,pulse,72,0,$07,0, 4,pulse,69,0,$07,0, 4,pulse,74,0,$07,0
                .char 4,pulse,72,0,$07,0, 7,pulse,69,0,$08,0
                .char 3,noise-256,raw+5-256,0,$06,0, 3,saw,21,0,$06,0
                .char 3,noise-256,raw+4-256,0,$06,0, 9,saw,19,-4,$09,0
                .byte 0
triumphNotes    .char 2,noise-256,raw+60-256,0,$05,0
                .char 5,pulse,60,0,$08,0, 5,pulse,64,0,$08,0, 5,pulse,67,0,$08,0, 10,pulse,72,0,$09,0
                .char 5,pulse,67,0,$08,0, 24,pulse,76,0,$0b,0
                .byte 0
effectTable     := [dareNotes, dareNearNotes, clockNotes, appearNotes, levelNotes, goldNotes, biteNotes, starNotes, freezeNotes, tagNotes, triumphNotes]
effectLow       .byte <effectTable
effectHigh      .byte >effectTable
; What the first and second voice of the second chip add, in semitones.
effectLayerOne  .char -12,-12,-12,-12,-12,-12,-12,-12,-12,-12,-12
effectLayerTwo  .char 7,7,0,7,7,7,-5,7,-5,0,-5
