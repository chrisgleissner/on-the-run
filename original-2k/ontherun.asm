; On the Run, 1991, by Christian Gleissner ("Greez"): the program sent to the 2 KB competition of 64'er.
; Translated for 64tass from the original source, see source-1991.txt. The comments are the original ones.
; Names of the original end in "_"; a number behind it is the block in which the name is local.
        * = $0801
        .word $080b, 1991       ; 1991 SYS 2061
        .text $9e, "2061", 0, 0, 0

                                ; o n    t h e    r u n
                                ; ein 16-sprites action-game
                                ; begonnen am 5.mai '91
                                ; (c)91 by greez
rashi_  = $d011                 ; raster-register hi
raslo_  = $d012                 ; lo
irr_    = $d019                 ; irq request register
imr_    = irr_+1                ; irq mas register
border_ = $d020                 ; rahmen und
pic_    = $d021                 ; bildschirm
irqold_ = $ea31                 ; alter sytem-irq
irqend_ = $ea81                 ; end of irq
freqhi_ = $d401                 ; hifrequenz des sid
loudness_= $d418                ; lautstaerke !
zgr0_   = $02                   ; fuer sprite sub-routs !
joy_    = $91                   ; nach abfrage -> wert
zgr1_   = $96                   ; fuer koo-set !
zgr2_   = $97                   ; fuer ras1 oder ras2 !
stage_  = $9b                   ; spielstufe (1-5)
player_ = $9e                   ; player one or two
time1_  = $9f                   ; zeit-1.ziffer(3-0)
time2_  = $a0                   ; 2.ziffer(9-0)
timelow_= $a4                   ; low-zeit (von 20-00)
stel1_  = $05f5                 ; die 2 stellen
stel2_  = stel1_+1              ; der time !
pnt1lo_ = $7c
pnt1hi_ = $7d                   ; punkte player 1 und 2
pnt2lo_ = $7e
pnt2hi_ = $7f
hi1lo_  = $80
hi1hi_  = $81
hi2lo_  = $82                   ; hiscores player 1 und 2
hi2hi_  = $83
dislo_  = $84                   ; abstand der
dishi_  = $85                   ; beiden kopf-sprites
port_   = $86                   ; joy von pl1 (0=1,1=2 !)
rechen1_= $87                   ; rechn.-zwisch.speicher1
rechen2_= $88                   ; 2
rechen3_= $89                   ; 3
rechen4_= $8a                   ; 4
celle1_ = $a5
celle2_ = $a6                   ; zwischen-speicher
celle3_ = $a7
bt1_    = $a8                   ; zw-speicher fuer player-
bt2_    = $a9                   ; changing
sprcel_ = $fb                   ; pos von ghost veraendern
sprcelw_= $fc
xhicel_ = $92
tabzeig_= $fd
zeiger1_= $fe                   ; in welche richtung ?
zeiger2_= $ff                   ; feuer-zeiger fuer oberen
char_   = $d000
spr0_   = $d000
spr1_   = $d002
spr2_   = $d004                 ; sprite
spr3_   = $d006                 ; x-koordinaten
spr4_   = $d008                 ; fuer
spr5_   = $d00a                 ; alle sprites
spr6_   = $d00c
spr7_   = $d00e
sprhi_  = $d010                 ; ueberlauf der x-koo.
tab1_   = $c800                 ; tabelle 1 (fuer sprites)
tab2_   = $c900                 ; tabelle 2 (same as up)
random_ = $d41b                 ; rauschgenerator !
chrout_ = $ffd2                 ; char ausgeben
intout_ = $bdcd                 ; integer-wert ausgeben
setpos_ = $fff0                 ; cursor setzen
strout_ = $ab1e                 ; ac=lo/y=hi !!
picinit_= $e5a0                 ; vicregs loeschen usw.
clrhome_= $e544                 ; pic loeschen
getchar_= $ffe4                 ; zeichen per get holen
                                ; hauptprogramm !!!!
masteprg_
        sei                     ; hier bei nmi !
                                ; ton vorbereiten
        lda #$f0                ; endlos
        sta $d406               ; release
        sta $d40d
        sta $d418
        lda #$21
        sta $d404               ; rechteck
        jsr clrhome_
        ldx #07                 ; alles loeschen
        .byte $2c
initmas_
        ldx #03
        lda #00                 ; nur die punkte
lp_2
        sta pnt1lo_,x
        dex
        bpl lp_2
        stx tabzeig_            ; init
        inx
        stx player_             ; player=1 !
        stx freqhi_-1           ; lofreq loeschen
        inx
        stx stage_              ; stage 1
        stx $d408               ; niedrige freq
zeigtitel_
        ldx #00                 ; von 00
        stx $d015               ; sprites aus
        stx border_             ; alles
        stx pic_                ; auf black
        stx spr7_
        stx spr7_+1
        ldy #21                 ; bis 21
        jsr showpic_            ; titelbild !!
                                ; evtl. berichtigen
        ldx player_
        beq newnum_2            ; falls ohnehin 1 !
        inc $07b2               ; sonst 2 !
        bne jumpwei_2
                                ; neuen wert laden(falls pl=1)
newnum_2
        inc tabzeig_            ; erhoehen
        ldx tabzeig_
        lda ghosttab_,x
        sta sprcel_             ; und wert storen!
        sta sprcelw_
jumpwei_2
        jsr waitmove_
        jsr showgame_           ; game-pic bauen!
        jmp setplr_             ; player bericht.
                                ; und los gehts !
                                ; first irq !!!!!
irqinit_
        sei                     ; irq sperren
        lda #<irqnew_
        ldx #>irqnew_
        sta $0314               ; neuer irq
        stx $0315
        lda #$81
        sta imr_
        lda #$c0                ; irq auf unteren
        sta raslo_              ; rand stellen(c0)
        lda rashi_
        and #$7f
        sta rashi_
                                ; sprites vorbereiten
        lda #$3e                ; zeiger auf $3e
        sta 2040                ; (fuer fuehrer)
        lda #$3f                ; und 3f(fuer begl.)
        ldx #7
l1_3
        sta 2040,x              ; richten !!
        dex
        bne l1_3
        dex                     ; sprites ein
        stx $d015
        stx $d01c               ; multicolor !!
        lda #15
        ldx #06
l9_3
        sta $d027,x             ; sprites nr.1-6
        dex                     ; auf hellgrau
        bne l9_3                ; stellen !!
                                ; sprite-speicher 1+2 belegen
        stx zgr2_               ; auf 1.irq stellen
fill1_
        lda #140                ; x-koordinate !
        sta tab1_,x
        lda #200
        sta tab2_,x
        inx
        lda #92                 ; y-koordinate
        sta tab1_,x
        lda #188
        sta tab2_,x
        inx
        lda #00                 ; x-ueberlauf
        sta tab1_,x
        sta tab2_,x
        inx
        cpx #93                 ; groesse=93  bytes
        bcc fill1_              ; (15bytes*7sprites)
                                ; (abstand=5pixels)
        cli                     ; freigabe !!
                                ; dauernde ausgabe des scores !
                                ; distance ausgeben
showscore_
during_4
        lda #158                ; auf gelb !
        jsr chrout_
        clc
        ldy #34                 ; xpos
        ldx #12                 ; ypos
        jsr setpos_
        lda dishi_              ; ueberlauf ?
        bne ueber_4             ; falls ja !
        ldx dislo_              ; distance laden
        jsr intout_             ; und ausgeben
        jmp raus_4
ueber_4
        lda #33                 ; bei ueberlauf
        jsr chrout_             ; ein '!' raus !
        jsr chrout_
        jsr chrout_
raus_4
        ldx #03
        jsr spaces_4
                                ; score ausgeben (player2)
        lda #05
        jsr chrout_             ; score=weiss !
        clc
        ldy #14
        ldx #24                 ; cursor setzen
        jsr setpos_
        ldx pnt2lo_
        lda pnt2hi_             ; score laden
        jsr intout_             ; und raus !
        ldx #04
        jsr spaces_4            ; 4 spaces
                                ; hiscore von player 2
        ldy #31
        ldx #24
        clc
        jsr setpos_
        ldx hi2lo_              ; hiscore pl2
        lda hi2hi_
        jsr intout_
        jmp showscore_          ; und again
spaces_4
                                ; spaces ausgeben (im xreg)
        lda #32                 ; spaces
lp3_4
        jsr chrout_             ; ausgeben
        dex
        bne lp3_4               ; schon fertig
aende_4
        rts                     ; dann ende !
                                ; irq - haupt - coding !!!!!
                                ; irq vom vic ?
irqnew_
        lda irr_
        sta irr_
        bmi rasirq_             ; falls vom vic !
        lda $dc0d
        cli
        jmp $ea81               ; sonst zum system
                                ; raster-irq-rout 1 oder 2 ??
rasirq_
        lda zgr2_
        beq rasirq1_            ; 1te ras-rout
        jmp rasirq2_            ; 2te ras-rout
rasirq1_
                                ; sprite-speicher scrollen
        inc zgr2_               ; auf 2te rout setzen
        ldy #03                 ; (am anfang der tab
l3_
        ldx #110                ; werden 3bytes
l4_
        lda tab1_-1,x           ; frei !!!)
        sta tab1_,x             ; speicher
        lda tab2_-1,x           ; verschieben
        sta tab2_,x
        dex
        bne l4_                 ; um 1 byte
        dey                     ; 3mal scrollen
        bne l3_                 ; insgesamt also 3bytes
                                ; sprite-werte richtig stellen
                                ; (fuer das 1. sprite !
        ldx #05
l5_5
        lda tab1_,x
        sta tab1_-3,x
        lda tab2_,x
        sta tab2_-3,x
        dex
        bne l5_5
                                ; sprite-colours setzen
col1_
        ldx #10                 ; hellrot !
        stx $d025               ; color0
        ldx #01
        stx $d026               ; color1 =weiss !
        dex
        stx $d027               ; color2=schwarz  !
                                ; joystick 1+2 abfragen
                                ; port 1
joy1_
        lda $dc00               ; joy nr.2 abfragen
        stx zgr0_               ; (fuer unterrouts)
        stx zgr1_               ; fuer kooset
        stx zeiger2_            ; fire sperren !
einsp_6
        sta joy_                ; joy sichern
        ror                     ; um 1 bit scrollen
        bcs w0_6
        jsr up_
w0_6
        ror                     ; die einzelnen
        bcs w1_6
        jsr down_               ; richtungen
w1_6
        ror 
        bcs w2_6                ; werden abgefragt
        jsr left_
w2_6
        ror 
        bcs w3_6
        jsr right_
w3_6
        ror 
        bcs ende_6              ; kein bit gesetzt
        jsr fire_
                                ; port 2
ende_6
        ldx zgr0_
        bne tabset_             ; falls schon 2.mal
        inc zgr0_               ; sonst erhoehen !
        inc zeiger2_            ; feuer erlauben
        lda zeiger1_            ; kollision ?
        bne tabset_             ; falls ja !
joy2_
        lda $dc01               ; joy nr.1 abfragen
        jmp einsp_6
                                ; tabellenzeiger berichtigen
                                ; erst tab 1 setzen !!
tabset_
        ldx #$de                ; code fuer dec,x
        ldy #$ce                ; code fuer dec(abs)
        stx b10_
        sty b11_                ; und setzen !
again_
        ldx #02
b10_
        dec b1_,x               ; decrem (c5->c4)
        txa
        clc                     ; um 6 erhoehen
        adc #06                 ; (auf nexte tab !)
        tax
        cpx #39                 ; schon fertig ?
        bcc b10_                ; falls noch nicht !
b11_
        dec b9_+2               ; last tab - zeiger !
        ldx zgr1_
        bne irqset_             ; ende,falls 2mal !
                                ; koordinaten setzen
        jsr kooset_             ; und sprites setzen
        inc zgr1_               ; sonst increment
        ldx #$fe                ; code fuer inc,x
        ldy #$ee                ; code fuer inc(abs)
        stx b10_
        sty b11_                ; und setzen !
        bne again_              ; unbedingt again !
                                ; neuen irq zum einschalten der
                                ; zweiten 8 sprites festlegen
irqset_
        lda #145                ; neuer vic-irq !!
        sta $d012
                                ; entfernung der beiden
                                ; fuehrer ermitteln;(dislo=wert)
                                ; (falls dishi=1 -> dis too big)
jumpget_
        jsr getdis_             ; distance holen
                                ; score+ton berechnen
        jsr setpnt_             ; score berechnen!
                                ; ende des rasterirq's
        jmp irqend_             ; endeeeeeeeee !!!
                                ; sub-routs fuer sprite-movement
                                ; up up up up up
up_
        ldx zgr0_               ; sprite 1 oder 2 ?
        bne s2_8                ; falls=1 dann spr2!
                                ; sprite nr 1
        ldx tab1_+1             ; ykoo.spr1 laden
        ldy #58                 ; oben = zeile 58
        bne s4_8                ; unbedingt !!!
                                ; sprite nr 2
s2_8
        ldx tab2_+1             ; ykoo.spr2 laden
        ldy #154                ; oben = zeile 154
s4_8
        dex                     ; um 1 eniedrigen
        sty byte1_+1            ; und speichern
byte1_
        cpx #00                 ; oberer rand ?
        bcs wei1_8              ; falls nein weiter
        inx                     ; und wieder increm !
wei1_8
        ldy zgr0_
        bne s3_8
                                ; sprite nr 1
        stx tab1_+1             ; sonst speichern
        rts
                                ; sprite nr 2
s3_8
        stx tab2_+1             ; und speichern
movend_8
        rts                     ; und ende
                                ; down down down down
down_
        ldx zgr0_               ; sprite 1 oder 2 ?
        bne s2_9                ; falls=1 dann spr2!
                                ; sprite nr 1
        ldx tab1_+1             ; ykoo.spr1 laden
        ldy #125                ; unten = zeile 125
        bne s4_9                ; unbedingt !!!
                                ; sprite nr 2
s2_9
        ldx tab2_+1             ; ykoo.spr2 laden
        ldy #221                ; unten = zeile 221
s4_9
        inx                     ; um 1 erhoehen
        sty byte2_+1
byte2_
        cpx #00                 ; unterer rand ?
        bcc wei1_9              ; falls nein weiter
        dex                     ; sonst wieder dec!
wei1_9
        ldy zgr0_
        bne s3_9
                                ; sprite nr 1
        stx tab1_+1             ; sonst speichern
        rts
                                ; sprite nr 2
s3_9
        stx tab2_+1             ; und speichern
movend_9
        rts                     ; und ende
                                ; left left left
left_
        ldx zgr0_               ; sprite 1 oder 2 ?
        bne s2_10               ; falls=1 dann spr2!
                                ; sprite nr 1
        ldx tab1_               ; xkoo.spr1 laden
        ldy tab1_+2             ; hi-byte
        jmp s4_10               ; unbedingt !!!
                                ; sprite nr 2
s2_10
        ldx tab2_               ; xkoo.spr2 laden
        ldy tab2_+2             ; hi-byte
s4_10
        dex                     ; um 1 erniedrigen
        cpx #23                 ; linker  rand ?
        bcs hibyt_10            ; falls groesser !
        cpy #1                  ; hibyte not set ?
        beq hibyt_10            ; sonst weiter !!
        inx                     ; wieder berichtigen
hibyt_10
        ldy zgr0_
        bne s3_10
                                ; sprite nr 1
        stx tab1_               ; sonst speichern
        cpx #$ff                ; unterlauf ??
        bne movend_10           ; kein un\erlauf !
        dec tab1_+2             ; sonst hi-byte set
        rts
                                ; sprite nr 2
s3_10
        stx tab2_               ; und speichern
        cpx #$ff                ; unterlauf ??
        bne movend_10           ; kein unterlauf !
        dec tab2_+2             ; sonst hi-byte set
movend_10
        rts                     ; und ende
                                ; right right right
right_
        ldx zgr0_               ; sprite 1 oder 2 ?
        bne s2_11               ; falls=1 dann spr2!
                                ; sprite nr 1
        ldx tab1_               ; xkoo.spr1 laden
        ldy tab1_+2             ; x-hikoo nach yreg
        jmp s4_11               ; unbedingt !!!
                                ; sprite nr 2
s2_11
        ldx tab2_               ; xkoo.spr2 laden
        ldy tab2_+2             ; x-hikoo nach yreg
s4_11
        inx                     ; um 1 erhoehen
        php                     ; status sichern !!
        cpx #65                 ; rechter rand ?
        bcc hibyt_11            ; falls kleiner !!
        cpy #1                  ; falls h-byte setted
        bne hibyt_11            ; ende !!
        dex                     ; wieder berichtigen
hibyt_11
        ldy zgr0_
        bne s3_11
                                ; sprite nr 1
        stx tab1_               ; sonst speichern
        plp                     ; status holen
        bne movend_11           ; kein ueberlauf !
        ldx #01
        stx tab1_+2             ; sonst hi-byte set
        rts
                                ; sprite nr 2
s3_11
        stx tab2_               ; und speichern
        plp                     ; status holen
        bne movend_11           ; kein ueberlauf !
        ldx #01
        stx tab2_+2             ; sonst hi-byte set
movend_11
        rts                     ; und ende
                                ; fire fire fire
fire_
        lda zeiger2_            ; falls abfrage
        beq end_12              ; fuer oberen, feuer
                                ; nicht erlauben
        lda joy_                ; joywert wieder hol.
        ror                     ; und in carry
        bcs unten_12            ; falls nichtoben!
        jsr up_                 ; 1-mal y-koo dec
unten_12
        ror                     ; in carry !
        bcs links_12
        jsr down_               ; 1-mal y-koo inc
links_12
        ror 
        bcs rechts_12
        jsr left_               ; 1-mal x-koo dec
rechts_12
        ror 
        bcs end_12              ; garnix pushed !
        jsr right_              ; 1-mal x-koo inc
end_12
        rts
                                ; deshalb ende !!
                                ; setzen der sprites gemaess tab
                                ; x-lo und y koordinaten
kooset_
        ldx #0
b1_
        lda tab2_,x             ; sprite 1
        sta spr0_,x             ; speichern
b2_
        lda tab2_+15,x          ; sprite 2
        sta spr1_,x
b3_
        lda tab2_+30,x          ; sprite 3
        sta spr2_,x
b4_
        lda tab2_+45,x          ; sprite 4
        sta spr3_,x
b5_
        lda tab2_+60,x          ; sprite 5
        sta spr4_,x
b6_
        lda tab2_+75,x          ; sprite 6
        sta spr5_,x
b7_
        lda tab2_+90,x          ; sprite 7
        sta spr6_,x
        inx
        cpx #02                 ; zwei durchlaeufe
        bne b1_                 ; schon gemacht ?
                                ; x-hi koordinaten
        ldy #$00
        sty sprhi_
        lda #01                 ; accu mit startwert
b9_
        ldx tab2_+2,y
        beq loop_13             ; falls=0 again
        ora sprhi_
        sta sprhi_
        sec                     ; carry = 1
loop_13
        pha                     ; und sichern
        tya                     ; y-reg. in accu
        clc
        adc #15                 ; 15 addieren
        tay                     ; y nach accu
        pla                     ; accu wieder holen
        rol                     ; bit scrollen
        bcc b9_                 ; falls nicht fertig
        rts                     ; und ende
                                ; game-pic aufbauen !!
                                ; pic mit stage vollwriten
showgame_
        jsr clrhome_            ; pic clearen
        lda #$04
        ldx #$d8                ; werte wieder
        sta lp1_14+2            ; richtig
        stx lp2_14+2            ; herstellen
        lda stage_
        clc                     ; stage vorbereiten
        adc #48
col3_
        ldy #02                 ; rot !
lp0_14
        ldx #00
lp1_14
        sta $0400,x             ; 255 zeichen !
        pha
        tya
lp2_14
        sta $d800,x
        pla
        dex
        bne lp1_14
        inc lp1_14+2            ; hi-bytes
        inc lp2_14+2            ; erhoehen
        ldx lp2_14+2
        cpx #$da
        bcc lp0_14              ; falls noch oben!
col4_
        ldy #05                 ; gruen
        cpx #$dc
        bcc lp0_14
                                ; titel-zeilen ausgeben
        ldx #21                 ; von
        ldy #30                 ; bis !
        jsr showpic_
        lda #32                 ; space !
        sta $0427               ; ausgeben
        sta $07e7
        lda #07                 ; time auf
        sta $d9f5
        sta $d9f6
        sta $d9ed
        rts                     ; ende
                                ; raster-irq , 2. teil
                                ; (fuer die zweiten 8 sprites)
rasirq2_
        jsr kooset_             ; sprites setzen
                                ; kollision ?
        lda $d01e               ; sprite-sprite-kol.
        bpl aend_15             ; ext.sprite nicht!
        lda #01                 ; marke:kollision
        .byte $2c
aend_15
        lda #00                 ; marke:no koll.
        sta zeiger1_            ; und storen
        lda #$c0                ; irq wieder auf
        sta $d012               ; haupt-ras stellen
        lda #00
        sta zgr2_               ; wieder auf 1.rasirq
                                ; stellen !!
col2_
        lda #13                 ; farbe fuer 2.sprite
        sta $d025               ; kette=hellgruen !!
                                ; time neu stellen
settime_
        dec timelow_            ; timelow runter
        dec sprcelw_
        lda sprcelw_            ; schon veraendern?
        bne zeit_15             ; falls nicht 0
                                ; pos. fuer ext.sprite neu
                                ; berechnen
extsprite_
                                ; sprite bewegen(zufall)
        lda sprcel_
        sta sprcelw_
                                ; y-pos
getit_16
        jsr getrnd_             ; zahl holen
        cmp #154
        bcc getit_16            ; falls zu klein
        cmp #221
        bcs getit_16            ; falls zu gross
        sta spr7_+1             ; und storen
                                ; x-pos
        jsr getrnd_             ; xhi holen
        cmp #150                ; groesser als 200?
        bcs set_16              ; falls xhi = 1
clear_16
        ldy #0
clear2_16
        jsr getrnd_             ; falls xhi = 0
        cmp #23
        bcc clear2_16           ; falls zu klein
        bcs storex_16
set_16
        ldy #$80
set2_16
        jsr getrnd_             ; zahl holen
        cmp #65
        bcs set2_16             ; falls zu gross
storex_16
        sta spr7_               ; x-koo
        sty xhicel_             ; und zwischenspeic
zeit_15
        lda sprhi_              ; vic-register
        ldy xhicel_             ; wert laden
        beq clearen_15          ; falls xhi = 0
        ora #%10000000          ; setzen
        .byte $2c
clearen_15
        and #%01111111          ; loeschen
        sta sprhi_              ; und in vic setzen
        lda timelow_
        bne ggl_15
                                ; jede sekunde pos. aendern
        lda #50                 ; falls 50 mal
        sta timelow_
        dec time2_              ; 2.ziffer runter
        bpl ggl_15              ; falls = 0
        lda #09
        sta time2_              ; 2.ziffer neu set!
        dec time1_              ; 1.ziffer runter
        bpl ggl_15              ; falls>=0
        jmp stopirq_            ; falls ende
                                ; time setzen
ggl_15
        clc                     ; add.vorbereiten
        lda time1_
        adc #$30                ; erhoehen
        sta stel1_              ; und setzen
        lda time2_
        adc #$30                ; erhoehen
        sta stel2_              ; und setzen
        jmp irqend_             ; irq beenden !!
                                ; s u b r o u t s
                                ; entfernung der beiden
                                ; fuehrer ermitteln
                                ; y-koordinate
                                ; werte voneinander abziehen
getdis_
        lda tab2_+1             ; y-koo2 laden
        sec                     ; und die koordinate
        sbc #96                 ; berichtigen (-96)
        sec
        sbc tab1_+1             ; ykoo1 abziehen
        bcs storey_17           ; falls nicht < 0
        eor #$ff                ; sonst umdrehen
        tax
        inx                     ; plus 1
        txa
storey_17
        sta rechen1_            ; und storen
                                ; x-koordinate
                                ; groesseren wert suchen
        ldx tab1_+2             ; xhi1 laden
        cpx tab2_+2             ; xhi2 abziehen
        sec                     ; carry set
        bmi xh2xh1_17           ; xhi2>xhi1 !!
        bne xh1xh2_17           ; xhi2<xhi1 !!
        beq gleich_17
                                ; beide hi-werte ungleich
xh2xh1_17
        lda tab2_               ; tab2 ist groesser
        sbc tab1_               ; tab1 abziehen
show_17
        bcs ueberl_17           ; nicht showbar
jump_17
        sta rechen2_            ; und speichern
        jmp addkoo_17           ; ende
xh1xh2_17
        lda tab1_
        sbc tab2_               ; tab1-tab2
        jmp show_17             ; zeigen oder nicht
                                ; beide hi-werte gleich
gleich_17
        lda tab1_
        sbc tab2_               ; subtrahieren
        bcs jump_17             ; falls schon fertig
        eor #$ff                ; umdrehen
        tax
        inx                     ; plus 1
        txa
        jmp jump_17             ; und ende
                                ; x- und y-koordinaten addieren
addkoo_17
        clc
        lda rechen1_
        adc rechen2_
        sta dislo_              ; in dislo !
        bcs ueberl_17           ; falls zu gross
        lda #00                 ; kein ueberlauf
        .byte $2c
ueberl_17
        lda #01                 ; ueberlauf
weiii_17
        sta dishi_
        rts                     ; und ende !!
                                ; punkte und tonhoehe setzen
setpnt_
        lda dishi_              ; ueberlauf ?
        bne ueber_18            ; falls ja !
        lda dislo_              ; sonst dis holen
        cmp #02
        bcs wei2_18             ; nicht genau
        inc pic_                ; innen flimmern
        lda #100                ; genau
        bne addi_18             ; gleich !!
wei2_18
        ldx #00
        stx pic_
        tay                     ; sichern
        cmp #15                 ; falls kleiner
        bcc unter16_18          ; 16 !
        cmp #32                 ; kleiner als
        bcs weiter_18           ; 32 ?
        lda #01                 ; um 1 hoch
        .byte $2c
unter16_18
        eor #%00001111          ; umdrehen
        inc border_             ; flimmern
addi_18
        jsr add_18              ; zum punktestand
        jmp pushfre_18
weiter_18
        ldx #00
        stx border_
        tya                     ; holen
        clc
        lsr                     ; teil groesser
        lsr                     ; 16 an die
        lsr                     ; null-stelle
        lsr                     ; scrollen
        and #%00001000
        pha                     ; sichern
        beq weda_18             ; keine ueberschrei
        lda #$81                ; rauschen ein
        .byte $2c
weda_18
        lda #00                 ; rauschen aus
        sta $d40b               ; setzen
        pla                     ; wieder holen
        jsr sub_18              ; subtrahieren !
        tya                     ; ton
        .byte $2c
pushfre_18
        lda #00                 ; kein ton
        and #%11110000          ; wegschneiden !
        sta freqhi_
fullpow_18
        lda #$0f
        sta loudness_           ; loudness full !
                                ; hi-scores setzen
sethi_
                                ; nur plr2 kann punkte machen!
pnts2_18
        lda pnt2hi_             ; pnts mit hiscore
        cmp hi2hi_              ; comparen
        beq set1_18
        bcc endpnts_18
        bcs set2_18
set1_18
        ldx pnt2lo_
        cpx hi2lo_
        bcc endpnts_18
set2_18
        sta hi2hi_              ; sonst
        stx hi2lo_              ; transfer !
endpnts_18
        rts                     ; und ende
ueber_18
        lda #16                 ; player2-verfolger
        jsr sub_18              ; um 16  erniedrigen
        lda #$ff
        sta freqhi_             ; und freq full !
        bne sethi_              ; hiscores setzen!
add_18
        clc                     ; ergebnis zum
        adc pnt2lo_             ; punktestand
        sta pnt2lo_             ; addieren (pl2!)
        bcc endadd_18
        inc pnt2hi_             ; falls ueberlauf
        bne endadd_18
        dec pnt2hi_             ; hi-byte-ueberlauf
        ldx #$ff
        stx pnt2lo_
endadd_18
        rts
sub_18
        sec
        sta bbt_18+1            ; ablegen
        lda pnt2lo_
bbt_18
        sbc #00                 ; von pl2 abziehen
        bcs endsub_18           ; falls kein unterl
        ldx pnt2hi_
        bne ww_18               ; falls nicht
        txa                     ; lo-byte
        beq endsub_18           ; auch auf 00 !
ww_18
        dec pnt2hi_
endsub_18
        sta pnt2lo_             ; speichern
        rts
                                ; beenden des irq's und ver-
                                ; zweigen in hauptprogramm
                                ; game aus oder nur level ?
stopirq_
        lda #00
        sta loudness_           ; ton aus
        sta imr_                ; vicirq's sperren
        pla
        pla
        pla                     ; stack
        pla                     ; aufraeumen
        pla                     ; (=irq - end !!)
        pla
        jsr clrhome_            ; pic clear
        lda player_
        bne waita_19            ; falls schon beide!
        inc player_             ; player auf 2
        jmp zeigtitel_          ; falls noch nich
                                ; falls neue stage beginnt
waita_19
        inc stage_
        dec player_             ; player auf pl1
        lda stage_              ; schon alle
        cmp #06                 ; stages ?
        beq gameend_            ; falls game=emde!
        jmp zeigtitel_
                                ; game   ist  zu  ende  !!!!
                                ; scores ausgeben
gameend_
        lda #150                ; auf hellrot !
        jsr chrout_
        ldx #30                 ; die 3 anzeigen
        ldy #44                 ; ausgeben
        jsr showpic_            ; und raus !
                                ; ausgabe des scores,distance
                                ; usw. an best.plaetzen
numout_
        ldx #00                 ; init
lp1_20
        ldy numtab_,x           ; x-pos
        inx
        lda numtab_,x           ; y-pos
        inx
        stx celle3_             ; sichern
        tax
        clc                     ; setzen !
        jsr setpos_             ; und cursor-set
        ldx celle3_             ; holen
        ldy numtab_,x           ; herkunft-lo
        sty bb1_20+1            ; sichern(lo-wert)
        iny                     ; erhoehen
        sty bb2_20+1            ; sichern(hi-wert)
        inx
        stx celle3_             ; xreg sichern
bb1_20
        ldx $00                 ; lo-
bb2_20
        lda $00                 ; hi-byte laden
        jsr intout_             ; und raus
        ldx celle3_             ; xreg wieder holen
bt4_20
        cpx #11                 ; fertig mit score
        bcc lp1_20              ; falls nein !
                                ; winner ermitteln
        ldy #26                 ; cursor setzen
        ldx #13
        jsr setpos_
        lda pnt1hi_             ; hibytes
        cmp pnt2hi_             ; vergleichen
        beq gleich_19           ; plr2=plr1
        bcs plr2_19             ; plr2>plr1
        bcc aendee_19           ; plr1>plr2(1 ist
                                ; schon gesetzt !)
gleich_19
        lda pnt1lo_             ; lobytes
        cmp pnt2lo_             ; vergleichen
        bcs plr2_19             ; '2' ausgeben
        bcc aendee_19
plr2_19
        inc $05fa               ; 1 zu 2 aendern
aendee_19
        jmp initmas_            ; und zum hauptprg
                                ; spieler wexeln
                                ; player(1/2)berichtigen
                                ; zeit setzen
setplr_
        lda #5                  ; auf weiss !
        jsr chrout_
        ldy #50
        lda #3
        ldx #0                  ; auf 30 !
        sta time1_
        stx time2_
        sty timelow_
        lda player_             ; plr1or2 ?
        beq plr1_21             ; falls plr 1 !
plr2_21
        lda #02                 ; oben auf rot
        ldx #05
        sta col3_+1             ; unten auf gruen
        stx col4_+1
        lda #13                 ; pl1=gruen
        ldy #10                 ; pl2=rot
        dec joy1_+1             ; joy umstellen
        inc joy2_+1             ; 1 zu 0 und anders
        dec $07c6               ; unten auf 1
        jmp out_21              ; (oben ist 2)
plr1_21
        lda #05                 ; oben auf gruen
        ldx #02
        sta col3_+1             ; unten auf rot
        stx col4_+1
        lda #10                 ; pl1=rot
        ldy #13                 ; pl2=gruen
        inc joy1_+1
        dec joy2_+1             ; joys umstellen
        dec $0406               ; oben auf 1
        dec $05ed               ; mitte auf 1
                                ; (unten ist 2)
out_21
        sta col1_+1             ; und farben
        sty col2_+1             ; setzen
                                ; (hi-)scores vertauschen
        ldy #02
        ldx #$ff                ; scores vert.
        stx celle1_
        ldx #01
lllp_21
        lda pnt1lo_,x
        pha
        lda pnt2lo_,x           ; points ver-
        sta pnt1lo_,x           ; tauschen
        pla
        sta pnt2lo_,x
        dex
        cpx celle1_             ; schon ende ?
        bne lllp_21
        dey
        beq weadde_21           ; schon 2-mal?
        ldx #03
        stx celle1_             ; y ist eins !!!
        ldx #05                 ; vertauschen
        bne lllp_21
                                ; score+hiscore player1 raus
weadde_21
        clc
        ldy #31
        ldx #00
        jsr setpos_             ; hiscore pl1
        ldx hi1lo_
        lda hi1hi_
        jsr intout_
        clc
        ldy #14
        ldx #0                  ; cursor setzen
        jsr setpos_             ; fuer punkte1
        ldx pnt1lo_
        lda pnt1hi_
        jsr intout_             ; und raus
irqagain_
        jmp irqinit_            ; und los gehts!!
                                ; t e x t e/ z a h l e n
begintxt_
txt0_
        .byte 156               ; lila
        .byte 79,78,32,32,32,32,84,72,69
        .byte 0
txt1_
        .byte 155               ; hellgrau
        .byte 125,183,125,125,32,125,125,183,125
        .byte 0
txt2_
        .byte 154               ; hellblau
        .byte 171,99,189,125,32,125,125,32,125
        .byte 0
txt3_
        .byte 31                ; blau
        .byte 125,32,109,125,32,125,125,32,125
        .byte 0
txt4_
        .byte 156               ; lila
        .byte 125,32,170,125,175,125,125,32,125
        .byte 0,13              ; return
txt5_
        .byte 129               ; orange
        .byte 40,67,41,49,57,57,49,32,66,89,32,71,82,69,69,90
        .byte 0
txt6_
        .byte 155               ; hellgrau
joytxt_
        .byte 80,82,69,83,83,32,70,73,82,69,44,80,76,46,49,33
        .byte 0
playtxt_
        .byte 154               ; hellblau
        .byte 80,76,65,89,69,82,50,32,83,67,79,82,69,58,32,32,32,32,32,32,32,32,32,72,73,83,67,79,82,69,58,32,32,32,32,32,32,32,32
        .byte 0
stattxt_
        .byte 154               ; gelb
        .byte 32,32,32,76,69,65,68,69,82,58,80,76,46,50,32,32,84,73,77,69,58,51,48,32,32,68,73,83,84,65,78,67,69,58,32,32,32,32,32,32
        .byte 0
wintxt_
        .byte 150               ; hellrot
        .byte 87,73,78,78,69,82,32,73,83,58,80,76,46,49
        .byte 0
pnt1_
        .byte 155               ; hellgrau
        .byte 80,78,84,83,32,79,70,32,80,76,46,49,58; points1
        .byte 0
pnt2_
        .byte 80,76,46,50,58    ; points2
        .byte 0
pnt3_
        .byte 72,73,32,80,76,49,58; hiscore1
        .byte 0
pnt4_
        .byte 80,76,50,58       ; hiscore2
        .byte 0
                                ; tabelle fuer texte
postab_
        .byte 15,1,<txt0_
        .byte 15,4,<txt1_       ; titel-zeile
        .byte 15,5,<txt2_       ; ravers !!
        .byte 15,6,<txt3_
        .byte 15,7,<txt4_
        .byte 12,9,<txt5_       ; copyright
        .byte 12,23,<txt6_      ; press fire
        .byte 0,0,<playtxt_     ; game-txt up
        .byte 0,24,<playtxt_    ; game-txt down
        .byte 0,12,<stattxt_    ; game-txt mid
        .byte 13,12,<wintxt_    ; winner is ...
        .byte 11,15,<pnt1_      ; pnts of pl.1:
        .byte 19,16,<pnt2_      ; pnts of pl.2:
        .byte 11,18,<pnt3_      ; hiscore1
        .byte 14,19,<pnt4_      ; hiscore2
                                ; ordnung:byte1,2:pos von cursor
                                ; byte3:pos von string
                                ; tabelle fuer zahlen
numtab_
        .byte 24,15,pnt2lo_     ; score1
        .byte 24,16,pnt1lo_     ; score2
        .byte 18,18,hi2lo_      ; hi1
        .byte 18,19,hi1lo_      ; hi2
                                ; ordnung:byte1,2:pos(x/y)
                                ; byte3  :celle der zahl
                                ; (lo->zeropage)
                                ; auf fire warten
                                ; (von player 1/2 !!)
waitmove_
                                ; erst warteschleife !
        ldy #$ff
ll0_22
        ldx #$ff
ll1_22
        bit $00
        nop
        dex
        bne ll1_22
        dey
        bne ll0_22
                                ; joy abfragen
loop_22
        ldx $dc00
        ldy $dc01
        lda player_             ; welcher spieler
        bne pl2_22              ; muss joy moven ?
        tya                     ; port1
        .byte $24               ; bit-befehl !
pl2_22
        txa                     ; port2
        and #%00010000          ; weg damit !
        cmp #%00010000          ; fire pushed ?
        beq loop_22             ; falls nix pushed
endwait_22
        rts
                                ; zufallszahl im akku
getrnd_
        ldx $d012
        lda $dc04
        eor $00,x
        eor $d012
        rts
                                ; titel/game-bild aufbauen
showpic_
        stx byt1_24+1           ; von
        sty byt2_+1             ; bis !
byt1_24
        ldx #$00
looop_24
        lda postab_,x           ; x-koordinate
        tay
        inx                     ; erhoehen
        lda postab_,x           ; y-koordinate
        sta rechen3_            ; zw-speicher !
        inx
        txa
        sta rechen2_            ; sichern
        ldx rechen3_            ; wieder laden
textout_
        clc
        jsr setpos_             ; pos. setzen
        ldx rechen2_            ; zeiger nach xreg
        lda postab_,x           ; lo-byte(string)
        inx
        ldy #>begintxt_         ; hibyte(gleich!
        jsr strout_             ; ausgeben
        ldx rechen2_
        inx                     ; berichtigen !
byt2_
        cpx #21                 ; 21 werte !!!
        bcc looop_24            ; (6 zeilen!)
        rts
                                ; tabelle fuer das ghost-sprite
ghosttab_
        .byte 88,69,49,28,8      ; as submitted; the saved source has 130,100,70,45,20

        ; two sprites, multicolour: head and body
        .byte %01010011,%00000001,%01010101
        .byte %01000000,%00000101,%10010110
        .byte %01010000,%00010110,%10101010
        .byte %10010100,%00010110,%11101011
        .byte %10010100,%01010110,%10101010
        .byte %10010101,%01010101,%10101010
        .byte %01010101,%01010101,%01010101
        .byte %01010101,%01101001,%01101101
        .byte %01101001,%01101110,%01101001
        .byte %10111001,%01101110,%01101001
        .byte %10111001,%01101110,%01010101
        .byte %10111001,%01101111,%10101010
        .byte %11111001,%01101111,%10111110
        .byte %11111001,%01101111,%10111110
        .byte %11111001,%01101111,%10111110
        .byte %11111001,%01101111,%10111110
        .byte %11111001,%01011011,%10111110
        .byte %11100101,%00011011,%10111110
        .byte %11100100,%00010110,%10111110
        .byte %10010100,%00000101,%10101010
        .byte %01010000,%00000001,%01010101
        .byte $40

        .byte %01010101,%00000001,%01010101
        .byte %01000000,%00000101,%01010101
        .byte %01010000,%00010111,%11111111
        .byte %11010100,%00011111,%11111111
        .byte %11110100,%01011111,%10101010
        .byte %11110101,%01111110,%10101010
        .byte %10111101,%01111110,%01010101
        .byte %10111101,%01111010,%01010101
        .byte %10101101,%01111001,%01010101
        .byte %01101101,%01111001,%01010101
        .byte %01101101,%01111001,%01010101
        .byte %01101101,%01111001,%01010101
        .byte %01101101,%01111001,%01010101
        .byte %01101101,%01111010,%01010101
        .byte %10101101,%01111110,%01010101
        .byte %10111101,%01111110,%10101010
        .byte %10111101,%01011111,%10101010
        .byte %11110101,%00011111,%11111111
        .byte %11110100,%00010111,%11111111
        .byte %11010100,%00000101,%01010101
        .byte %01010000,%00000001,%01010101
        .byte $40
