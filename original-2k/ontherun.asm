; On the Run, 1991, by Christian Gleissner ("Greez"): the program sent to the 2 KB competition of 64'er.
; Translated for 64tass from the original source, see source-1991.txt. The comments are the original ones.
; The labels and constants have new names. See source-1991.txt for the original names.

; BASIC launcher
    * = $0801
    .word $080b, 1991                                       ; 1991 SYS 2061
    .text $9e, "2061", 0, 0, 0

; Registers, game state and ROM routines
; o n    t h e    r u n
; ein 16-sprites action-game
; begonnen am 5.mai '91
; (c)91 by greez
rasterHigh                      = $d011                     ; raster-register hi
rasterLow                       = $d012                     ; lo
vicInterruptStatus              = $d019                     ; irq request register
vicInterruptMask                = vicInterruptStatus+1      ; irq mas register
borderColor                     = $d020                     ; rahmen und
backgroundColor                 = $d021                     ; bildschirm
kernalIrqHandler                = $ea31                     ; alter sytem-irq
kernalIrqExit                   = $ea81                     ; end of irq
sidVoice1FrequencyHigh          = $d401                     ; hifrequenz des sid
sidVolume                       = $d418                     ; lautstaerke !

controlledSerpent               = $02                       ; fuer sprite sub-routs !
joystickState                   = $91                       ; nach abfrage -> wert
coordinateWritePass             = $96                       ; fuer koo-set !
rasterPass                      = $97                       ; fuer ras1 oder ras2 !

gameStage                       = $9b                       ; spielstufe (1-5)
leaderPlayerIndex               = $9e                       ; player one or two
timerTens                       = $9f                       ; zeit-1.ziffer(3-0)
timerOnes                       = $a0                       ; 2.ziffer(9-0)
timerFrames                     = $a4                       ; low-zeit (von 20-00)
timerTensScreen                 = $05f5                     ; die 2 stellen
timerOnesScreen                 = timerTensScreen+1         ; der time !

score1Low                       = $7c
score1High                      = $7d                       ; punkte player 1 und 2
score2Low                       = $7e
score2High                      = $7f
highScore1Low                   = $80
highScore1High                  = $81
highScore2Low                   = $82                       ; hiscores player 1 und 2
highScore2High                  = $83

headDistanceLow                 = $84                       ; abstand der
headDistanceHigh                = $85                       ; beiden kopf-sprites
joystickPort                    = $86                       ; joy von pl1 (0=1,1=2 !)
verticalHeadDistance            = $87                       ; rechn.-zwisch.speicher1
horizontalDistanceOrTextIndex   = $88                       ; 2
textCursorRow                   = $89                       ; 3
unusedCalculationScratch        = $8a                       ; 4
scoreSwapStopIndex              = $a5
unusedGeneralScratch            = $a6                       ; zwischen-speicher
resultTableIndex                = $a7
unusedPlayerChangeScratchFirst  = $a8                       ; zw-speicher fuer player-
unusedPlayerChangeScratchSecond = $a9                       ; changing
ballMovePeriod                  = $fb                       ; pos von ghost veraendern
ballMoveCountdown               = $fc
ballXHighMask                   = $92
ballPeriodIndex                 = $fd
ballCollisionFlag               = $fe                       ; in welche richtung ?
followerFireEnabled             = $ff                       ; feuer-zeiger fuer oberen

unusedSprite0XAlias             = $d000
sprite0X                        = $d000
sprite1X                        = $d002
sprite2X                        = $d004                     ; sprite
sprite3X                        = $d006                     ; x-koordinaten
sprite4X                        = $d008                     ; fuer
sprite5X                        = $d00a                     ; alle sprites
sprite6X                        = $d00c
sprite7X                        = $d00e
spriteXHighBits                 = $d010                     ; ueberlauf der x-koo.
leaderTrail                     = $c800                     ; tabelle 1 (fuer sprites)
followerTrail                   = $c900                     ; tabelle 2 (same as up)
sidOscillator3Output            = $d41b                     ; rauschgenerator !

printCharacter                  = $ffd2                     ; char ausgeben
printUnsignedInteger            = $bdcd                     ; integer-wert ausgeben
setCursor                       = $fff0                     ; cursor setzen
printString                     = $ab1e                     ; ac=lo/y=hi !!
initializeScreenEditor          = $e5a0                     ; vicregs loeschen usw.
clearScreenAndHome              = $e544                     ; pic loeschen
readKey                         = $ffe4                     ; zeichen per get holen

; Startup and round title
; hauptprogramm !!!!
gameEntry
    sei                                                     ; hier bei nmi !
    ; ton vorbereiten
    lda #$f0                                                ; endlos
    sta $d406                                               ; release
    sta $d40d
    sta $d418
    lda #$21
    sta $d404                                               ; rechteck
    jsr clearScreenAndHome
    ldx #07                                                 ; alles loeschen
    .byte $2c
resetGame .block
        ldx #03
        lda #00                                             ; nur die punkte
    clearScoreBytes
        sta score1Low,x
        dex
        bpl clearScoreBytes
        stx ballPeriodIndex                                 ; init
        inx
        stx leaderPlayerIndex                               ; player=1 !
        stx sidVoice1FrequencyHigh-1                        ; lofreq loeschen
        inx
        stx gameStage                                       ; stage 1
        stx $d408                                           ; niedrige freq
    showRoundTitle
        ldx #00                                             ; von 00
        stx $d015                                           ; sprites aus
        stx borderColor                                     ; alles
        stx backgroundColor                                 ; auf black
        stx sprite7X
        stx sprite7X+1
        ldy #21                                             ; bis 21
        jsr drawScreenText                                  ; titelbild !!
        ; evtl. berichtigen
        ldx leaderPlayerIndex
        beq loadNextBallPeriod                              ; falls ohnehin 1 !
        inc $07b2                                           ; sonst 2 !
        bne waitAndStartRound
        ; neuen wert laden(falls pl=1)
    loadNextBallPeriod
        inc ballPeriodIndex                                 ; erhoehen
        ldx ballPeriodIndex
        lda ballMovePeriods,x
        sta ballMovePeriod                                  ; und wert storen!
        sta ballMoveCountdown
    waitAndStartRound
        jsr waitForFire
        jsr drawPlayfield                                   ; game-pic bauen!
        jmp configureRound                                  ; player bericht.
    .endblock
    ; und los gehts !

; Raster setup and starting positions
; first irq !!!!!
initializeRasterInterrupt
    sei                                                     ; irq sperren
    lda #<dispatchInterrupt
    ldx #>dispatchInterrupt
    sta $0314                                               ; neuer irq
    stx $0315
    lda #$81
    sta vicInterruptMask
    lda #$c0                                                ; irq auf unteren
    sta rasterLow                                           ; rand stellen(c0)
    lda rasterHigh
    and #$7f
    sta rasterHigh
    ; sprites vorbereiten
    .block
        lda #$3e                                            ; zeiger auf $3e
        sta 2040                                            ; (fuer fuehrer)
        lda #$3f                                            ; und 3f(fuer begl.)
        ldx #7
    setBodySpritePointers
        sta 2040,x                                          ; richten !!
        dex
        bne setBodySpritePointers
        dex                                                 ; sprites ein
        stx $d015
        stx $d01c                                           ; multicolor !!
        lda #15
        ldx #06
    setBodySpriteColors
        sta $d027,x                                         ; sprites nr.1-6
        dex                                                 ; auf hellgrau
        bne setBodySpriteColors                             ; stellen !!
    .endblock
    ; sprite-speicher 1+2 belegen
    stx rasterPass                                          ; auf 1.irq stellen
initializeSerpentTrails
    lda #140                                                ; x-koordinate !
    sta leaderTrail,x
    lda #200
    sta followerTrail,x
    inx
    lda #92                                                 ; y-koordinate
    sta leaderTrail,x
    lda #188
    sta followerTrail,x
    inx
    lda #00                                                 ; x-ueberlauf
    sta leaderTrail,x
    sta followerTrail,x
    inx
    cpx #93                                                 ; groesse=93  bytes
    bcc initializeSerpentTrails                             ; (15bytes*7sprites)
    ; (abstand=5pixels)
    cli                                                     ; freigabe !!

; Live score and distance display
; dauernde ausgabe des scores !
    ; distance ausgeben
refreshHud .block
    printHeadDistance
        lda #158                                            ; auf gelb !
        jsr printCharacter
        clc
        ldy #34                                             ; xpos
        ldx #12                                             ; ypos
        jsr setCursor
        lda headDistanceHigh                                ; ueberlauf ?
        bne printDistanceOverflow                           ; falls ja !
        ldx headDistanceLow                                 ; distance laden
        jsr printUnsignedInteger                            ; und ausgeben
        jmp printScores
    printDistanceOverflow
        lda #33                                             ; bei ueberlauf
        jsr printCharacter                                  ; ein '!' raus !
        jsr printCharacter
        jsr printCharacter
    printScores
        ldx #03
        jsr printSpaces
        ; score ausgeben (player2)
        lda #05
        jsr printCharacter                                  ; score=weiss !
        clc
        ldy #14
        ldx #24                                             ; cursor setzen
        jsr setCursor
        ldx score2Low
        lda score2High                                      ; score laden
        jsr printUnsignedInteger                            ; und raus !
        ldx #04
        jsr printSpaces                                     ; 4 spaces
        ; hiscore von player 2
        ldy #31
        ldx #24
        clc
        jsr setCursor
        ldx highScore2Low                                   ; hiscore pl2
        lda highScore2High
        jsr printUnsignedInteger
        jmp refreshHud                                      ; und again
    printSpaces
        ; spaces ausgeben (im xreg)
        lda #32                                             ; spaces
    printNextSpace
        jsr printCharacter                                  ; ausgeben
        dex
        bne printNextSpace                                  ; schon fertig
    returnFromPrintingSpaces
        rts                                                 ; dann ende !
    .endblock

; Interrupt dispatch and upper raster pass
; irq - haupt - coding !!!!!
    ; irq vom vic ?
dispatchInterrupt
    lda vicInterruptStatus
    sta vicInterruptStatus
    bmi dispatchRasterInterrupt                             ; falls vom vic !
    lda $dc0d
    cli
    jmp $ea81                                               ; sonst zum system
    ; raster-irq-rout 1 oder 2 ??
dispatchRasterInterrupt
    lda rasterPass
    beq upperRasterPass                                     ; 1te ras-rout
    jmp lowerRasterPass                                     ; 2te ras-rout
upperRasterPass
    ; sprite-speicher scrollen
    inc rasterPass                                          ; auf 2te rout setzen
    ldy #03                                                 ; (am anfang der tab
shiftTrailsByOneByte
    ldx #110                                                ; werden 3bytes
shiftTrailBytePair
    lda leaderTrail-1,x                                     ; frei !!!)
    sta leaderTrail,x                                       ; speicher
    lda followerTrail-1,x                                   ; verschieben
    sta followerTrail,x
    dex
    bne shiftTrailBytePair                                  ; um 1 byte
    dey                                                     ; 3mal scrollen
    bne shiftTrailsByOneByte                                ; insgesamt also 3bytes
    ; sprite-werte richtig stellen
    ; (fuer das 1. sprite !
    .block
        ldx #05
    restoreHeadCoordinateBytes
        lda leaderTrail,x
        sta leaderTrail-3,x
        lda followerTrail,x
        sta followerTrail-3,x
        dex
        bne restoreHeadCoordinateBytes
    .endblock
    ; sprite-colours setzen
loadLeaderSpriteColor
    ldx #10                                                 ; hellrot !
    stx $d025                                               ; color0
    ldx #01
    stx $d026                                               ; color1 =weiss !
    dex
    stx $d027                                               ; color2=schwarz  !

; Joystick input
; joystick 1+2 abfragen
    ; port 1
readJoystick1 .block
        lda $dc00                                           ; joy nr.2 abfragen
        stx controlledSerpent                               ; (fuer unterrouts)
        stx coordinateWritePass                             ; fuer kooset
        stx followerFireEnabled                             ; fire sperren !
    decodeJoystickState
        sta joystickState                                   ; joy sichern
        ror                                                 ; um 1 bit scrollen
        bcs checkDown
        jsr moveUp
    checkDown
        ror                                                 ; die einzelnen
        bcs checkLeft
        jsr moveDown                                        ; richtungen
    checkLeft
        ror
        bcs checkRight                                      ; werden abgefragt
        jsr moveLeft
    checkRight
        ror
        bcs checkFire
        jsr moveRight
    checkFire
        ror
        bcs advanceJoystickRead                             ; kein bit gesetzt
        jsr repeatFollowerMovement
        ; port 2
    advanceJoystickRead
        ldx controlledSerpent
        bne selectLeaderTrail                               ; falls schon 2.mal
        inc controlledSerpent                               ; sonst erhoehen !
        inc followerFireEnabled                             ; feuer erlauben
        lda ballCollisionFlag                               ; kollision ?
        bne selectLeaderTrail                               ; falls ja !
    readJoystick2
        lda $dc01                                           ; joy nr.1 abfragen
        jmp decodeJoystickState
    .endblock

; Sprite source patching and raster handoff
; tabellenzeiger berichtigen
    ; erst tab 1 setzen !!
selectLeaderTrail
    ldx #$de                                                ; code fuer dec,x
    ldy #$ce                                                ; code fuer dec(abs)
    stx patchSpriteCoordinatePage
    sty patchSpriteXHighPage                                ; und setzen !
patchCoordinateSources
    ldx #02
patchSpriteCoordinatePage
    dec setSpriteCoordinates.loadHeadCoordinates,x          ; decrem (c5->c4)
    txa
    clc                                                     ; um 6 erhoehen
    adc #06                                                 ; (auf nexte tab !)
    tax
    cpx #39                                                 ; schon fertig ?
    bcc patchSpriteCoordinatePage                           ; falls noch nicht !
patchSpriteXHighPage
    dec setSpriteCoordinates.loadSpriteXHigh+2              ; last tab - zeiger !
    ldx coordinateWritePass
    bne scheduleLowerRasterPass                             ; ende,falls 2mal !
    ; koordinaten setzen
    jsr setSpriteCoordinates                                ; und sprites setzen
    inc coordinateWritePass                                 ; sonst increment
    ldx #$fe                                                ; code fuer inc,x
    ldy #$ee                                                ; code fuer inc(abs)
    stx patchSpriteCoordinatePage
    sty patchSpriteXHighPage                                ; und setzen !
    bne patchCoordinateSources                              ; unbedingt again !
    ; neuen irq zum einschalten der
    ; zweiten 8 sprites festlegen
scheduleLowerRasterPass
    lda #145                                                ; neuer vic-irq !!
    sta $d012
    ; entfernung der beiden
    ; fuehrer ermitteln;(dislo=wert)
    ; (falls dishi=1 -> dis too big)
updateHeadDistance
    jsr measureHeadDistance                                 ; distance holen
    ; score+ton berechnen
    jsr updateFollowerScoreAndSound                         ; score berechnen!
    ; ende des rasterirq's
    jmp kernalIrqExit                                       ; endeeeeeeeee !!!

; Serpent movement
; sub-routs fuer sprite-movement
    ; up up up up up
moveUp .block
        ldx controlledSerpent                               ; sprite 1 oder 2 ?
        bne loadFollowerYUp                                 ; falls=1 dann spr2!
        ; sprite nr 1
        ldx leaderTrail+1                                   ; ykoo.spr1 laden
        ldy #58                                             ; oben = zeile 58
        bne stepYUp                                         ; unbedingt !!!
        ; sprite nr 2
    loadFollowerYUp
        ldx followerTrail+1                                 ; ykoo.spr2 laden
        ldy #154                                            ; oben = zeile 154
    stepYUp
        dex                                                 ; um 1 eniedrigen
        sty compareTopEdge+1                                ; und speichern
    compareTopEdge
        cpx #00                                             ; oberer rand ?
        bcs selectYAfterUp                                  ; falls nein weiter
        inx                                                 ; und wieder increm !
    selectYAfterUp
        ldy controlledSerpent
        bne storeFollowerYUp
        ; sprite nr 1
        stx leaderTrail+1                                   ; sonst speichern
        rts
        ; sprite nr 2
    storeFollowerYUp
        stx followerTrail+1                                 ; und speichern
    returnFromMoveUp
        rts                                                 ; und ende
    .endblock

    ; down down down down
moveDown .block
        ldx controlledSerpent                               ; sprite 1 oder 2 ?
        bne loadFollowerYDown                               ; falls=1 dann spr2!
        ; sprite nr 1
        ldx leaderTrail+1                                   ; ykoo.spr1 laden
        ldy #125                                            ; unten = zeile 125
        bne stepYDown                                       ; unbedingt !!!
        ; sprite nr 2
    loadFollowerYDown
        ldx followerTrail+1                                 ; ykoo.spr2 laden
        ldy #221                                            ; unten = zeile 221
    stepYDown
        inx                                                 ; um 1 erhoehen
        sty compareBottomEdge+1
    compareBottomEdge
        cpx #00                                             ; unterer rand ?
        bcc selectYAfterDown                                ; falls nein weiter
        dex                                                 ; sonst wieder dec!
    selectYAfterDown
        ldy controlledSerpent
        bne storeFollowerYDown
        ; sprite nr 1
        stx leaderTrail+1                                   ; sonst speichern
        rts
        ; sprite nr 2
    storeFollowerYDown
        stx followerTrail+1                                 ; und speichern
    returnFromMoveDown
        rts                                                 ; und ende
    .endblock

    ; left left left
moveLeft .block
        ldx controlledSerpent                               ; sprite 1 oder 2 ?
        bne loadFollowerXLeft                               ; falls=1 dann spr2!
        ; sprite nr 1
        ldx leaderTrail                                     ; xkoo.spr1 laden
        ldy leaderTrail+2                                   ; hi-byte
        jmp stepXLeft                                       ; unbedingt !!!
        ; sprite nr 2
    loadFollowerXLeft
        ldx followerTrail                                   ; xkoo.spr2 laden
        ldy followerTrail+2                                 ; hi-byte
    stepXLeft
        dex                                                 ; um 1 erniedrigen
        cpx #23                                             ; linker  rand ?
        bcs selectXAfterLeft                                ; falls groesser !
        cpy #1                                              ; hibyte not set ?
        beq selectXAfterLeft                                ; sonst weiter !!
        inx                                                 ; wieder berichtigen
    selectXAfterLeft
        ldy controlledSerpent
        bne storeFollowerXLeft
        ; sprite nr 1
        stx leaderTrail                                     ; sonst speichern
        cpx #$ff                                            ; unterlauf ??
        bne returnFromMoveLeft                              ; kein un\erlauf !
        dec leaderTrail+2                                   ; sonst hi-byte set
        rts
        ; sprite nr 2
    storeFollowerXLeft
        stx followerTrail                                   ; und speichern
        cpx #$ff                                            ; unterlauf ??
        bne returnFromMoveLeft                              ; kein unterlauf !
        dec followerTrail+2                                 ; sonst hi-byte set
    returnFromMoveLeft
        rts                                                 ; und ende
    .endblock

    ; right right right
moveRight .block
        ldx controlledSerpent                               ; sprite 1 oder 2 ?
        bne loadFollowerXRight                              ; falls=1 dann spr2!
        ; sprite nr 1
        ldx leaderTrail                                     ; xkoo.spr1 laden
        ldy leaderTrail+2                                   ; x-hikoo nach yreg
        jmp stepXRight                                      ; unbedingt !!!
        ; sprite nr 2
    loadFollowerXRight
        ldx followerTrail                                   ; xkoo.spr2 laden
        ldy followerTrail+2                                 ; x-hikoo nach yreg
    stepXRight
        inx                                                 ; um 1 erhoehen
        php                                                 ; status sichern !!
        cpx #65                                             ; rechter rand ?
        bcc selectXAfterRight                               ; falls kleiner !!
        cpy #1                                              ; falls h-byte setted
        bne selectXAfterRight                               ; ende !!
        dex                                                 ; wieder berichtigen
    selectXAfterRight
        ldy controlledSerpent
        bne storeFollowerXRight
        ; sprite nr 1
        stx leaderTrail                                     ; sonst speichern
        plp                                                 ; status holen
        bne returnFromMoveRight                             ; kein ueberlauf !
        ldx #01
        stx leaderTrail+2                                   ; sonst hi-byte set
        rts
        ; sprite nr 2
    storeFollowerXRight
        stx followerTrail                                   ; und speichern
        plp                                                 ; status holen
        bne returnFromMoveRight                             ; kein ueberlauf !
        ldx #01
        stx followerTrail+2                                 ; sonst hi-byte set
    returnFromMoveRight
        rts                                                 ; und ende
    .endblock

    ; fire fire fire
repeatFollowerMovement .block
        lda followerFireEnabled                             ; falls abfrage
        beq returnFromFire                                  ; fuer oberen, feuer
        ; nicht erlauben
        lda joystickState                                   ; joywert wieder hol.
        ror                                                 ; und in carry
        bcs repeatDownIfPressed                             ; falls nichtoben!
        jsr moveUp                                          ; 1-mal y-koo dec
    repeatDownIfPressed
        ror                                                 ; in carry !
        bcs repeatLeftIfPressed
        jsr moveDown                                        ; 1-mal y-koo inc
    repeatLeftIfPressed
        ror
        bcs repeatRightIfPressed
        jsr moveLeft                                        ; 1-mal x-koo dec
    repeatRightIfPressed
        ror
        bcs returnFromFire                                  ; garnix pushed !
        jsr moveRight                                       ; 1-mal x-koo inc
    returnFromFire
        rts
    .endblock
    ; deshalb ende !!

; Sprite coordinate output
; setzen der sprites gemaess tab
    ; x-lo und y koordinaten
setSpriteCoordinates .block
        ldx #0
    loadHeadCoordinates
        lda followerTrail,x                                 ; sprite 1
        sta sprite0X,x                                      ; speichern
    loadFirstBodyCoordinates
        lda followerTrail+15,x                              ; sprite 2
        sta sprite1X,x
    loadSecondBodyCoordinates
        lda followerTrail+30,x                              ; sprite 3
        sta sprite2X,x
    loadThirdBodyCoordinates
        lda followerTrail+45,x                              ; sprite 4
        sta sprite3X,x
    loadFourthBodyCoordinates
        lda followerTrail+60,x                              ; sprite 5
        sta sprite4X,x
    loadFifthBodyCoordinates
        lda followerTrail+75,x                              ; sprite 6
        sta sprite5X,x
    loadSixthBodyCoordinates
        lda followerTrail+90,x                              ; sprite 7
        sta sprite6X,x
        inx
        cpx #02                                             ; zwei durchlaeufe
        bne loadHeadCoordinates                             ; schon gemacht ?
        ; x-hi koordinaten
        ldy #$00
        sty spriteXHighBits
        lda #01                                             ; accu mit startwert
    loadSpriteXHigh
        ldx followerTrail+2,y
        beq advanceSpriteXHighMask                          ; falls=0 again
        ora spriteXHighBits
        sta spriteXHighBits
        sec                                                 ; carry = 1
    advanceSpriteXHighMask
        pha                                                 ; und sichern
        tya                                                 ; y-reg. in accu
        clc
        adc #15                                             ; 15 addieren
        tay                                                 ; y nach accu
        pla                                                 ; accu wieder holen
        rol                                                 ; bit scrollen
        bcc loadSpriteXHigh                                 ; falls nicht fertig
        rts                                                 ; und ende
    .endblock

; Playfield drawing
; game-pic aufbauen !!
    ; pic mit stage vollwriten
drawPlayfield .block
        jsr clearScreenAndHome                              ; pic clearen
        lda #$04
        ldx #$d8                                            ; werte wieder
        sta writeFieldCharacter+2                           ; richtig
        stx writeFieldColor+2                               ; herstellen
        lda gameStage
        clc                                                 ; stage vorbereiten
        adc #48
    loadUpperFieldColor
        ldy #02                                             ; rot !
    startFieldPage
        ldx #00
    writeFieldCharacter
        sta $0400,x                                         ; 255 zeichen !
        pha
        tya
    writeFieldColor
        sta $d800,x
        pla
        dex
        bne writeFieldCharacter
        inc writeFieldCharacter+2                           ; hi-bytes
        inc writeFieldColor+2                               ; erhoehen
        ldx writeFieldColor+2
        cpx #$da
        bcc startFieldPage                                  ; falls noch oben!
    loadLowerFieldColor
        ldy #05                                             ; gruen
        cpx #$dc
        bcc startFieldPage
        ; titel-zeilen ausgeben
        ldx #21                                             ; von
        ldy #30                                             ; bis !
        jsr drawScreenText
        lda #32                                             ; space !
        sta $0427                                           ; ausgeben
        sta $07e7
        lda #07                                             ; time auf
        sta $d9f5
        sta $d9f6
        sta $d9ed
        rts                                                 ; ende
    .endblock

; Lower raster pass and round timer
; raster-irq , 2. teil
    ; (fuer die zweiten 8 sprites)
lowerRasterPass .block
        jsr setSpriteCoordinates                            ; sprites setzen
        ; kollision ?
        lda $d01e                                           ; sprite-sprite-kol.
        bpl loadNoCollisionFlag                             ; ext.sprite nicht!
        lda #01                                             ; marke:kollision
        .byte $2c
    loadNoCollisionFlag
        lda #00                                             ; marke:no koll.
        sta ballCollisionFlag                               ; und storen
        lda #$c0                                            ; irq wieder auf
        sta $d012                                           ; haupt-ras stellen
        lda #00
        sta rasterPass                                      ; wieder auf 1.rasirq
        ; stellen !!
    loadFollowerSpriteColor
        lda #13                                             ; farbe fuer 2.sprite
        sta $d025                                           ; kette=hellgruen !!
        ; time neu stellen
    tickRound
        dec timerFrames                                     ; timelow runter
        dec ballMoveCountdown
        lda ballMoveCountdown                               ; schon veraendern?
        bne applyBallXHigh                                  ; falls nicht 0
        ; pos. fuer ext.sprite neu
        ; berechnen
    repositionBall .block
            ; sprite bewegen(zufall)
            lda ballMovePeriod
            sta ballMoveCountdown
            ; y-pos
        pickBallY
            jsr readRandomByte                              ; zahl holen
            cmp #154
            bcc pickBallY                                   ; falls zu klein
            cmp #221
            bcs pickBallY                                   ; falls zu gross
            sta sprite7X+1                                  ; und storen
            ; x-pos
            jsr readRandomByte                              ; xhi holen
            cmp #150                                        ; groesser als 200?
            bcs setBallXHigh                                ; falls xhi = 1
        clearBallXHigh
            ldy #0
        pickBallXOnLeft
            jsr readRandomByte                              ; falls xhi = 0
            cmp #23
            bcc pickBallXOnLeft                             ; falls zu klein
            bcs storeBallX
        setBallXHigh
            ldy #$80
        pickBallXOnRight
            jsr readRandomByte                              ; zahl holen
            cmp #65
            bcs pickBallXOnRight                            ; falls zu gross
        storeBallX
            sta sprite7X                                    ; x-koo
            sty ballXHighMask                               ; und zwischenspeic
        .endblock
    applyBallXHigh
        lda spriteXHighBits                                 ; vic-register
        ldy ballXHighMask                                   ; wert laden
        beq clearBallXHighBit                               ; falls xhi = 0
        ora #%10000000                                      ; setzen
        .byte $2c
    clearBallXHighBit
        and #%01111111                                      ; loeschen
        sta spriteXHighBits                                 ; und in vic setzen
        lda timerFrames
        bne displayRoundTimer
        ; jede sekunde pos. aendern
        lda #50                                             ; falls 50 mal
        sta timerFrames
        dec timerOnes                                       ; 2.ziffer runter
        bpl displayRoundTimer                               ; falls = 0
        lda #09
        sta timerOnes                                       ; 2.ziffer neu set!
        dec timerTens                                       ; 1.ziffer runter
        bpl displayRoundTimer                               ; falls>=0
        jmp finishRound                                     ; falls ende
        ; time setzen
    displayRoundTimer
        clc                                                 ; add.vorbereiten
        lda timerTens
        adc #$30                                            ; erhoehen
        sta timerTensScreen                                 ; und setzen
        lda timerOnes
        adc #$30                                            ; erhoehen
        sta timerOnesScreen                                 ; und setzen
        jmp kernalIrqExit                                   ; irq beenden !!
    .endblock

; Distance between serpent heads
; s u b r o u t s
    ; entfernung der beiden
    ; fuehrer ermitteln
    ; y-koordinate
    ; werte voneinander abziehen
measureHeadDistance .block
        lda followerTrail+1                                 ; y-koo2 laden
        sec                                                 ; und die koordinate
        sbc #96                                             ; berichtigen (-96)
        sec
        sbc leaderTrail+1                                   ; ykoo1 abziehen
        bcs storeVerticalDistance                           ; falls nicht < 0
        eor #$ff                                            ; sonst umdrehen
        tax
        inx                                                 ; plus 1
        txa
    storeVerticalDistance
        sta verticalHeadDistance                            ; und storen
        ; x-koordinate
        ; groesseren wert suchen
        ldx leaderTrail+2                                   ; xhi1 laden
        cpx followerTrail+2                                 ; xhi2 abziehen
        sec                                                 ; carry set
        bmi subtractLeaderXLow                              ; xhi2>xhi1 !!
        bne subtractFollowerXLow                            ; xhi2<xhi1 !!
        beq measureSamePageXDistance
        ; beide hi-werte ungleich
    subtractLeaderXLow
        lda followerTrail                                   ; tab2 ist groesser
        sbc leaderTrail                                     ; tab1 abziehen
    checkCrossPageDistanceOverflow
        bcs loadDistanceOverflow                            ; nicht showbar
    storeHorizontalDistance
        sta horizontalDistanceOrTextIndex                   ; und speichern
        jmp sumHeadDistances                                ; ende
    subtractFollowerXLow
        lda leaderTrail
        sbc followerTrail                                   ; tab1-tab2
        jmp checkCrossPageDistanceOverflow                  ; zeigen oder nicht
        ; beide hi-werte gleich
    measureSamePageXDistance
        lda leaderTrail
        sbc followerTrail                                   ; subtrahieren
        bcs storeHorizontalDistance                         ; falls schon fertig
        eor #$ff                                            ; umdrehen
        tax
        inx                                                 ; plus 1
        txa
        jmp storeHorizontalDistance                         ; und ende
        ; x- und y-koordinaten addieren
    sumHeadDistances
        clc
        lda verticalHeadDistance
        adc horizontalDistanceOrTextIndex
        sta headDistanceLow                                 ; in dislo !
        bcs loadDistanceOverflow                            ; falls zu gross
        lda #00                                             ; kein ueberlauf
        .byte $2c
    loadDistanceOverflow
        lda #01                                             ; ueberlauf
    storeDistanceHigh
        sta headDistanceHigh
        rts                                                 ; und ende !!
    .endblock

; Scoring and sound feedback
; punkte und tonhoehe setzen
updateFollowerScoreAndSound .block
        lda headDistanceHigh                                ; ueberlauf ?
        bne penalizeDistanceOverflow                        ; falls ja !
        lda headDistanceLow                                 ; sonst dis holen
        cmp #02
        bcs checkNearDistance                               ; nicht genau
        inc backgroundColor                                 ; innen flimmern
        lda #100                                            ; genau
        bne awardScoreBonus                                 ; gleich !!
    checkNearDistance
        ldx #00
        stx backgroundColor
        tay                                                 ; sichern
        cmp #15                                             ; falls kleiner
        bcc calculateNearScoreBonus                         ; 16 !
        cmp #32                                             ; kleiner als
        bcs handleFarDistance                               ; 32 ?
        lda #01                                             ; um 1 hoch
        .byte $2c
    calculateNearScoreBonus
        eor #%00001111                                      ; umdrehen
        inc borderColor                                     ; flimmern
    awardScoreBonus
        jsr addFollowerScore                                ; zum punktestand
        jmp loadSilentFrequency
    handleFarDistance
        ldx #00
        stx borderColor
        tya                                                 ; holen
        clc
        lsr                                                 ; teil groesser
        lsr                                                 ; 16 an die
        lsr                                                 ; null-stelle
        lsr                                                 ; scrollen
        and #%00001000
        pha                                                 ; sichern
        beq loadNoiseOff                                    ; keine ueberschrei
        lda #$81                                            ; rauschen ein
        .byte $2c
    loadNoiseOff
        lda #00                                             ; rauschen aus
        sta $d40b                                           ; setzen
        pla                                                 ; wieder holen
        jsr subtractFollowerScore                           ; subtrahieren !
        tya                                                 ; ton
        .byte $2c
    loadSilentFrequency
        lda #00                                             ; kein ton
        and #%11110000                                      ; wegschneiden !
        sta sidVoice1FrequencyHigh
    setFullVolume
        lda #$0f
        sta sidVolume                                       ; loudness full !
        ; hi-scores setzen
    updateFollowerHighScore
        ; nur plr2 kann punkte machen!
    compareScoreHighBytes
        lda score2High                                      ; pnts mit hiscore
        cmp highScore2High                                  ; comparen
        beq compareScoreLowBytes
        bcc returnFromHighScoreUpdate
        bcs storeFollowerHighScore
    compareScoreLowBytes
        ldx score2Low
        cpx highScore2Low
        bcc returnFromHighScoreUpdate
    storeFollowerHighScore
        sta highScore2High                                  ; sonst
        stx highScore2Low                                   ; transfer !
    returnFromHighScoreUpdate
        rts                                                 ; und ende
    penalizeDistanceOverflow
        lda #16                                             ; player2-verfolger
        jsr subtractFollowerScore                           ; um 16  erniedrigen
        lda #$ff
        sta sidVoice1FrequencyHigh                          ; und freq full !
        bne updateFollowerHighScore                         ; hiscores setzen!
    addFollowerScore
        clc                                                 ; ergebnis zum
        adc score2Low                                       ; punktestand
        sta score2Low                                       ; addieren (pl2!)
        bcc returnFromScoreAddition
        inc score2High                                      ; falls ueberlauf
        bne returnFromScoreAddition
        dec score2High                                      ; hi-byte-ueberlauf
        ldx #$ff
        stx score2Low
    returnFromScoreAddition
        rts
    subtractFollowerScore
        sec
        sta subtractScorePenalty+1                          ; ablegen
        lda score2Low
    subtractScorePenalty
        sbc #00                                             ; von pl2 abziehen
        bcs storeScoreAfterPenalty                          ; falls kein unterl
        ldx score2High
        bne borrowFromScoreHigh                             ; falls nicht
        txa                                                 ; lo-byte
        beq storeScoreAfterPenalty                          ; auch auf 00 !
    borrowFromScoreHigh
        dec score2High
    storeScoreAfterPenalty
        sta score2Low                                       ; speichern
        rts
    .endblock

; Round end and game results
; beenden des irq's und ver-
    ; zweigen in hauptprogramm
    ; game aus oder nur level ?
finishRound .block
        lda #00
        sta sidVolume                                       ; ton aus
        sta vicInterruptMask                                ; vicirq's sperren
        pla
        pla
        pla                                                 ; stack
        pla                                                 ; aufraeumen
        pla                                                 ; (=irq - end !!)
        pla
        jsr clearScreenAndHome                              ; pic clear
        lda leaderPlayerIndex
        bne advanceStage                                    ; falls schon beide!
        inc leaderPlayerIndex                               ; player auf 2
        jmp resetGame.showRoundTitle                        ; falls noch nich
        ; falls neue stage beginnt
    advanceStage
        inc gameStage
        dec leaderPlayerIndex                               ; player auf pl1
        lda gameStage                                       ; schon alle
        cmp #06                                             ; stages ?
        beq showGameResults                                 ; falls game=emde!
        jmp resetGame.showRoundTitle
        ; game   ist  zu  ende  !!!!
        ; scores ausgeben
    showGameResults
        lda #150                                            ; auf hellrot !
        jsr printCharacter
        ldx #30                                             ; die 3 anzeigen
        ldy #44                                             ; ausgeben
        jsr drawScreenText                                  ; und raus !
        ; ausgabe des scores,distance
        ; usw. an best.plaetzen
    printResultNumbers .block
            ldx #00                                         ; init
        printNextResultNumber
            ldy resultNumberPositions,x                     ; x-pos
            inx
            lda resultNumberPositions,x                     ; y-pos
            inx
            stx resultTableIndex                            ; sichern
            tax
            clc                                             ; setzen !
            jsr setCursor                                   ; und cursor-set
            ldx resultTableIndex                            ; holen
            ldy resultNumberPositions,x                     ; herkunft-lo
            sty loadResultLowByte+1                         ; sichern(lo-wert)
            iny                                             ; erhoehen
            sty loadResultHighByte+1                        ; sichern(hi-wert)
            inx
            stx resultTableIndex                            ; xreg sichern
        loadResultLowByte
            ldx $00                                         ; lo-
        loadResultHighByte
            lda $00                                         ; hi-byte laden
            jsr printUnsignedInteger                        ; und raus
            ldx resultTableIndex                            ; xreg wieder holen
        checkResultTableEnd
            cpx #11                                         ; fertig mit score
            bcc printNextResultNumber                       ; falls nein !
        .endblock
        ; winner ermitteln
        ldy #26                                             ; cursor setzen
        ldx #13
        jsr setCursor
        lda score1High                                      ; hibytes
        cmp score2High                                      ; vergleichen
        beq compareFinalScoreLowBytes                       ; plr2=plr1
        bcs showPlayer2Winner                               ; plr2>plr1
        bcc restartAfterResults                             ; plr1>plr2(1 ist
        ; schon gesetzt !)
    compareFinalScoreLowBytes
        lda score1Low                                       ; lobytes
        cmp score2Low                                       ; vergleichen
        bcs showPlayer2Winner                               ; '2' ausgeben
        bcc restartAfterResults
    showPlayer2Winner
        inc $05fa                                           ; 1 zu 2 aendern
    restartAfterResults
        jmp resetGame                                       ; und zum hauptprg
    .endblock

; Round setup and player swap
; spieler wexeln
    ; player(1/2)berichtigen
    ; zeit setzen
configureRound .block
        lda #5                                              ; auf weiss !
        jsr printCharacter
        ldy #50
        lda #3
        ldx #0                                              ; auf 30 !
        sta timerTens
        stx timerOnes
        sty timerFrames
        lda leaderPlayerIndex                               ; plr1or2 ?
        beq configurePlayer1Leader                          ; falls plr 1 !
    configurePlayer2Leader
        lda #02                                             ; oben auf rot
        ldx #05
        sta drawPlayfield.loadUpperFieldColor+1             ; unten auf gruen
        stx drawPlayfield.loadLowerFieldColor+1
        lda #13                                             ; pl1=gruen
        ldy #10                                             ; pl2=rot
        dec readJoystick1+1                                 ; joy umstellen
        inc readJoystick1.readJoystick2+1                   ; 1 zu 0 und anders
        dec $07c6                                           ; unten auf 1
        jmp applySerpentColors                              ; (oben ist 2)
    configurePlayer1Leader
        lda #05                                             ; oben auf gruen
        ldx #02
        sta drawPlayfield.loadUpperFieldColor+1             ; unten auf rot
        stx drawPlayfield.loadLowerFieldColor+1
        lda #10                                             ; pl1=rot
        ldy #13                                             ; pl2=gruen
        inc readJoystick1+1
        dec readJoystick1.readJoystick2+1                   ; joys umstellen
        dec $0406                                           ; oben auf 1
        dec $05ed                                           ; mitte auf 1
        ; (unten ist 2)
    applySerpentColors
        sta loadLeaderSpriteColor+1                         ; und farben
        sty lowerRasterPass.loadFollowerSpriteColor+1       ; setzen
        ; (hi-)scores vertauschen
        ldy #02
        ldx #$ff                                            ; scores vert.
        stx scoreSwapStopIndex
        ldx #01
    swapScoreByte
        lda score1Low,x
        pha
        lda score2Low,x                                     ; points ver-
        sta score1Low,x                                     ; tauschen
        pla
        sta score2Low,x
        dex
        cpx scoreSwapStopIndex                              ; schon ende ?
        bne swapScoreByte
        dey
        beq printUpperScores                                ; schon 2-mal?
        ldx #03
        stx scoreSwapStopIndex                              ; y ist eins !!!
        ldx #05                                             ; vertauschen
        bne swapScoreByte
        ; score+hiscore player1 raus
    printUpperScores
        clc
        ldy #31
        ldx #00
        jsr setCursor                                       ; hiscore pl1
        ldx highScore1Low
        lda highScore1High
        jsr printUnsignedInteger
        clc
        ldy #14
        ldx #0                                              ; cursor setzen
        jsr setCursor                                       ; fuer punkte1
        ldx score1Low
        lda score1High
        jsr printUnsignedInteger                            ; und raus
    .endblock
startRoundInterrupts
    jmp initializeRasterInterrupt                           ; und los gehts!!

; Screen text and position tables
; t e x t e/ z a h l e n
screenTextPage
titleHeading
    .byte 156                                               ; lila
    .byte 79,78,32,32,32,32,84,72,69
    .byte 0
titleArtworkTop
    .byte 155                                               ; hellgrau
    .byte 125,183,125,125,32,125,125,183,125
    .byte 0
titleArtworkUpperMiddle
    .byte 154                                               ; hellblau
    .byte 171,99,189,125,32,125,125,32,125
    .byte 0
titleArtworkLowerMiddle
    .byte 31                                                ; blau
    .byte 125,32,109,125,32,125,125,32,125
    .byte 0
titleArtworkBottom
    .byte 156                                               ; lila
    .byte 125,32,170,125,175,125,125,32,125
    .byte 0,13                                              ; return
copyrightNotice
    .byte 129                                               ; orange
    .byte 40,67,41,49,57,57,49,32,66,89,32,71,82,69,69,90
    .byte 0
firePrompt
    .byte 155                                               ; hellgrau
firePromptText
    .byte 80,82,69,83,83,32,70,73,82,69,44,80,76,46,49,33
    .byte 0
scoreHudText
    .byte 154                                               ; hellblau
    .byte 80,76,65,89,69,82,50,32,83,67,79,82,69,58,32,32,32,32,32,32,32,32,32,72,73,83,67,79,82,69,58,32,32,32,32,32,32,32,32
    .byte 0
roundHudText
    .byte 154                                               ; gelb
    .byte 32,32,32,76,69,65,68,69,82,58,80,76,46,50,32,32,84,73,77,69,58,51,48,32,32,68,73,83,84,65,78,67,69,58,32,32,32,32,32,32
    .byte 0
winnerText
    .byte 150                                               ; hellrot
    .byte 87,73,78,78,69,82,32,73,83,58,80,76,46,49
    .byte 0
player1ResultText
    .byte 155                                               ; hellgrau
    .byte 80,78,84,83,32,79,70,32,80,76,46,49,58            ; points1
    .byte 0
player2ResultText
    .byte 80,76,46,50,58                                    ; points2
    .byte 0
player1HighScoreText
    .byte 72,73,32,80,76,49,58                              ; hiscore1
    .byte 0
player2HighScoreText
    .byte 80,76,50,58                                       ; hiscore2
    .byte 0
    ; tabelle fuer texte
screenTextPositions
    .byte 15,1,<titleHeading
    .byte 15,4,<titleArtworkTop                             ; titel-zeile
    .byte 15,5,<titleArtworkUpperMiddle                     ; ravers !!
    .byte 15,6,<titleArtworkLowerMiddle
    .byte 15,7,<titleArtworkBottom
    .byte 12,9,<copyrightNotice                             ; copyright
    .byte 12,23,<firePrompt                                 ; press fire
    .byte 0,0,<scoreHudText                                 ; game-txt up
    .byte 0,24,<scoreHudText                                ; game-txt down
    .byte 0,12,<roundHudText                                ; game-txt mid
    .byte 13,12,<winnerText                                 ; winner is ...
    .byte 11,15,<player1ResultText                          ; pnts of pl.1:
    .byte 19,16,<player2ResultText                          ; pnts of pl.2:
    .byte 11,18,<player1HighScoreText                       ; hiscore1
    .byte 14,19,<player2HighScoreText                       ; hiscore2
    ; ordnung:byte1,2:pos von cursor
    ; byte3:pos von string
    ; tabelle fuer zahlen
resultNumberPositions
    .byte 24,15,score2Low                                   ; score1
    .byte 24,16,score1Low                                   ; score2
    .byte 18,18,highScore2Low                               ; hi1
    .byte 18,19,highScore1Low                               ; hi2
    ; ordnung:byte1,2:pos(x/y)
    ; byte3  :celle der zahl
    ; (lo->zeropage)

; Fire button wait
; auf fire warten
    ; (von player 1/2 !!)
waitForFire .block
        ; erst warteschleife !
        ldy #$ff
    delayOuterLoop
        ldx #$ff
    delayInnerLoop
        bit $00
        nop
        dex
        bne delayInnerLoop
        dey
        bne delayOuterLoop
        ; joy abfragen
    pollFireButton
        ldx $dc00
        ldy $dc01
        lda leaderPlayerIndex                               ; welcher spieler
        bne usePlayer2Joystick                              ; muss joy moven ?
        tya                                                 ; port1
        .byte $24                                           ; bit-befehl !
    usePlayer2Joystick
        txa                                                 ; port2
        and #%00010000                                      ; weg damit !
        cmp #%00010000                                      ; fire pushed ?
        beq pollFireButton                                  ; falls nix pushed
    returnAfterFire
        rts
    .endblock

; Pseudo-random byte
; zufallszahl im akku
readRandomByte
    ldx $d012
    lda $dc04
    eor $00,x
    eor $d012
    rts

; Screen text drawing
; titel/game-bild aufbauen
drawScreenText .block
        stx loadFirstTextIndex+1                            ; von
        sty compareTextEndIndex+1                           ; bis !
    loadFirstTextIndex
        ldx #$00
    positionNextText
        lda screenTextPositions,x                           ; x-koordinate
        tay
        inx                                                 ; erhoehen
        lda screenTextPositions,x                           ; y-koordinate
        sta textCursorRow                                   ; zw-speicher !
        inx
        txa
        sta horizontalDistanceOrTextIndex                   ; sichern
        ldx textCursorRow                                   ; wieder laden
    printPositionedText
        clc
        jsr setCursor                                       ; pos. setzen
        ldx horizontalDistanceOrTextIndex                   ; zeiger nach xreg
        lda screenTextPositions,x                           ; lo-byte(string)
        inx
        ldy #>screenTextPage                                ; hibyte(gleich!
        jsr printString                                     ; ausgeben
        ldx horizontalDistanceOrTextIndex
        inx                                                 ; berichtigen !
    compareTextEndIndex
        cpx #21                                             ; 21 werte !!!
        bcc positionNextText                                ; (6 zeilen!)
        rts
    .endblock

; Ball movement periods
; tabelle fuer das ghost-sprite
ballMovePeriods
    .byte 88,69,49,28,8                                     ; as submitted; the saved source has 130,100,70,45,20

; Serpent sprite data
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
