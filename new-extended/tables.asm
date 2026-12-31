; Tables of the front end that fill the gap between the packed picture and the character set.

; The first hall of fame. Points and rivals agree with the ratings.
famous          .macro
                .text \1
                .byte \2,\3,\4,\5,\6,\7,\8
                .endmacro
careerDefaults  .byte $4f,$54,$52,1           ; Mark and version of the file.
                .byte 2                       ; First rival: neither the weakest nor a strong one.
                .fill rivalCount,0            ; Stars per rival.
                .famous "ACE",$16,$00,6,2,$00,2,$50
                .famous "SID",$14,$50,4,2,$55,2,$30
                .famous "VIC",$13,$00,3,2,$60,2,$10
                .famous "CIA",$11,$50,2,2,$70,1,$95
                .famous "PLA",$10,$00,1,2,$80,1,$80
                .famous "ROM",$08,$50,1,2,$50,2,$25
                .famous "RAM",$07,$00,0,2,$60,2,$10
                .famous "BUS",$05,$50,0,2,$20,2,$60
                .byte 0
                .cerror * - careerDefaults != careerSize, "the defaults do not fill the career"
