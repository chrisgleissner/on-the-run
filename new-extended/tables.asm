; The first hall of fame, for one player and then for two.
famous          .macro
                .text \1
                .byte \2,\3,\4
                .endmacro
careerDefaults  .byte $4f,$54,$52,2           ; Mark and version of the file.
                .byte 0                       ; The first match starts with the first rival.
                .famous "ACE",$05,$00,$08
                .famous "SID",$03,$50,$07
                .famous "VIC",$02,$50,$06
                .famous "CIA",$01,$70,$05
                .famous "PLA",$01,$00,$04
                .famous "ROM",$00,$60,$03
                .famous "RAM",$00,$30,$02
                .famous "BUS",$00,$10,$01
                .famous "ACE",$05,$00,$10
                .famous "SID",$04,$00,$10
                .famous "VIC",$03,$00,$10
                .famous "CIA",$02,$50,$10
                .famous "PLA",$02,$00,$10
                .famous "ROM",$01,$50,$10
                .famous "RAM",$01,$00,$10
                .famous "BUS",$00,$50,$10
                .byte 0
                .cerror * - careerDefaults != careerSize, "the defaults do not fill the career"
