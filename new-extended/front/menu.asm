; Show the picture with a changing panel below it: menu, hall of fame and help.

panelRow        = 14
menuItems       = 4
idleTicks       = 200                         ; Units of two ticks before the tour moves on.
helpPages       = 3

; Draw the title. In: overlay and picture unpacked. Out: title state. Clobbers: A, X, Y.
drawTitle       jsr clearTextScreens
                ldx #0                        ; Colours follow the bitmap in the unpacked picture.
-               lda pictureColours,x
                sta fieldScreen,x
                lda pictureColours+$100,x
                sta fieldScreen+$100,x
                lda pictureColours+520,x
                sta colourRam,x
                lda pictureColours+520+$100,x
                sta colourRam+$100,x
                inx
                bne -
                ldx #7
-               lda pictureColours+$200,x
                sta fieldScreen+$200,x
                lda pictureColours+520+$200,x
                sta colourRam+$200,x
                dex
                bpl -
                ldx #screenColumns-1          ; Blank glyphs hide the change of mode in the next row.
-               lda #spaceGlyph
                sta fieldScreen+13*screenColumns,x
                dex
                bpl -
                ldx #0
                txa
-               sta fieldBitmap+13*320,x
                sta fieldBitmap+13*320+64,x
                inx
                bne -
                sta page
                sta idleTime
                ldx #spriteBytes-2            ; Remove the last notice.
-               sta popupImage,x
                dex
                bpl -
                ldx #sparkleLines-1           ; The notice sprite of the match holds the sparkle.
-               lda sparkleArt,x
                ldy sparkleRow,x
                sta popupImage,y
                dex
                bpl -
                lda #(popupImage-fieldSprites)/spriteBytes
                sta fieldScreen+spritePointerOffset+7
                jsr loadFaces
                lda #0
                tax
                jsr startMusic

; Draw the current panel. In: page. Clobbers: A, X, Y.
drawPage        ldx #panelRow
                jsr clearRows
                lda #0
                sta idleTime
                ldx page
                beq drawMenu
                dex
                bne +
                jmp drawHall
+               jmp drawHelp

; Draw the rival's card and the menu. In: choice, rival, career. Clobbers: A, X, Y.
drawMenu        ldx #panelRow
                jsr clearRows
                ldy #6                            ; Blue.
                lda choice
                bne +
                ldy #3
+               ldx #panelRow
                lda #3
                jsr drawFrame
                lda #<menuTexts
                ldy #>menuTexts
                jsr printList
                ldx #0
                ldy #0
                lda rival
                cmp unlocked
                beq +
                bcs _locked
+               lda #headKind
                jsr placeSprite
                ldy rival
                lda rivalColour,y
                sta frontColour
                tay
                ldx #panelRow+1
                lda #nameColumn
                jsr moveTo
                lda rival
                jsr putRival
                ldx #panelRow+1               ; How the rival plays.
                lda #traitColumn
                ldy #whiteColour
                jsr moveTo
                jsr putTrait
                lda #<strengthTexts
                ldy #>strengthTexts
                jsr printList
                ldx #panelRow+3
                lda #nameColumn+9
                ldy #whiteColour
                jsr moveTo
                ldx rival
                lda rivalStrength,x
                jsr putRating
                lda #0
                jsr putDecimal
                ldx #panelRow+3
                lda #nameColumn+15
                ldy #yellowColour
                jsr moveTo
                ldx rival
                lda careerStars,x
                jsr putStars
                jmp _items
_locked         lda #sleepKind
                jsr placeSprite
                lda #11
                sta frontColour
                lda #<lockedTexts
                ldy #>lockedTexts
                jsr printList
                ldx #panelRow+1
                lda #traitColumn+5
                ldy #lightGreyColour
                jsr moveTo
                ldx rival
                dex
                txa
                jsr putRival
_items          ldx #panelRow+3               ; Position in the ladder.
                lda #34
                ldy #greyColour
                jsr moveTo
                lda rival
                clc
                adc #1
                jsr putDigit
                lda #"/"
                jsr putCharacter
                lda #rivalCount
                jsr putDigit
                ldx #choiceLine               ; Light up the chosen word.
                jsr pointToScreenRow
                ldx choice
                beq _best
                ldy choiceColumn,x
                lda #arrowRightGlyph
                sta (screenPointer),y
                ldx #13
                lda #whiteColour
-               sta (colourPointer),y
                iny
                dex
                bne -
_best           lda hall+hallRating           ; The table's best rating, a goal in plain sight.
                pha
                ldx #bestLine
                lda #21
                ldy #whiteColour
                jsr moveTo
                pla
                jsr putDecimal
                lda hall+hallRating+1
                jsr putDecimal
                lda #spaceGlyph
                jsr putCharacter
                ldx #0
                jmp putInitials

; Write what the rival is known for. In: rival, position. Clobbers: A, X, Y.
putTrait        lda rival
                asl
                asl
                asl
                asl
                tay
                ldx #16
                stx counter
                ldx #0                        ; Skip the blanks that centre it on the banner.
_character      lda rivalTraits,y
                cmp #spaceGlyph
                bne +
                cpx #0
                beq _skip
+               inx
                jsr putCharacter
_skip           iny
                dec counter
                bne _character
                rts

; Write three stars. In: A number of full ones, position. Clobbers: A, X.
putStars        sta savedGlyph
                ldx #0
-               lda #starEmptyGlyph
                cpx savedGlyph
                bcs +
                lda #starFullGlyph
+               jsr putCharacter
                inx
                cpx #3
                bne -
                rts

; Draw the best results. In: hall. Clobbers: A, X, Y.
drawHall        lda #<hallTexts
                ldy #>hallTexts
                jsr printList
                lda #0
                sta hallPlace
_place          lda hallPlace
                clc
                adc #panelRow+2
                tax
                ldy hallPlace
                lda placeColour,y
                tay
                lda #4
                jsr moveTo
                lda hallPlace
                clc
                adc #1
                jsr putDigit
                lda #7
                sta screenColumn
                ldy hallPlace
                ldx hallOffset,y
                jsr putInitials
                lda #12
                sta screenColumn
                lda hall+hallRating,x
                jsr putRating
                lda hall+hallRating+1,x
                jsr putDecimal
                lda #18
                sta screenColumn
                lda hall+hallRival,x
                jsr putRival
                lda #28
                sta screenColumn
                lda hall+hallMine,x
                ldy hall+hallMine+1,x
                jsr putPoints
                lda #"-"
                jsr putCharacter
                lda hall+hallTheirs,x
                ldy hall+hallTheirs+1,x
                jsr putPoints
                inc hallPlace
                lda hallPlace
                cmp #hallEntries
                bne _place
                rts

; Write three initials. In: X offset of the hall entry. Clobbers: A; X preserved.
putInitials     lda hall,x
                jsr putCharacter
                lda hall+1,x
                jsr putCharacter
                lda hall+2,x
                jmp putCharacter

; Draw a page of three pictures with two lines each. In: page. Clobbers: A, X, Y.
drawHelp        lda page
                sec
                sbc #2
                tax
                lda helpLow,x
                ldy helpHigh,x
                jsr printList
                lda page
                sec
                sbc #2
                asl
                asl                           ; Four bytes per page, the last one is spare.
                sta helpIndex
                ldx #0
_item           ldy helpIndex
                lda helpColour,y
                sta frontColour,x
                lda helpKind,y
                pha
                txa
                asl
                adc #2
                tay
                pla
                jsr placeSprite
                inc helpIndex
                inx
                cpx #3
                bne _item
                rts

; Handle the joystick on the title. In: A newly pressed directions and fire.
; Out: a changed panel, or a match. Clobbers: A, X, Y.
titleInput      tay
                bne _pressed
                lda frame
                lsr
                bcs +
-               rts
+               ldx page                      ; Pages that the player opened stay.
                beq +
                ldx touring
                beq -
+               inc idleTime
                lda idleTime
                cmp #idleTicks
                bne -
                sta touring
                ldx page                      ; Hall, help, then two computers play.
                inx
                cpx #helpPages+2
                bcs +
                stx page
                jmp drawPage
+               jmp startDemo
_pressed        ldx page                      ; Any key leaves a page.
                beq _menu
                ldx touring                   ; The pages came by themselves: back to the menu.
                bne +
                ldx page
                inx                           ; The help has more pages, the others lead back.
                cpx #3
                bcc +
                cpx #helpPages+2
                bcc _turn
+               ldx #0
_turn           stx page
                jmp drawPage
_menu           sta pressed
                lda #clockEffect
                jsr startEffect
                lda pressed
                and #stickFire
                bne _choose
                lda pressed
                lsr
                bcc +
                dec choice
+               lsr
                bcc +
                inc choice
+               ldx choice
                bne _words
                lsr
                bcc +
                dec rival
+               lsr
                bcc _redraw
                inc rival
                bcs _redraw
_words          lsr                           ; The words stand side by side.
                bcc +
                dec choice
+               lsr
                bcc _redraw
                inc choice
_redraw         lda choice
                and #menuItems-1
                sta choice
                lda rival
                and #rivalCount-1
                sta rival
                lda #0
                sta idleTime
                jmp drawMenu
_choose         lda choice
                bne _notSolo
                lda unlocked
                cmp rival
                bcs +
                rts                           ; Locked rivals do not play.
+               lda #0
                sta mode
                jmp startMatch
_notSolo        cmp #1
                bne +
                sta mode
                jmp startMatch
+               sec
                sbc #1                        ; 2 opens the hall, 3 the help.
                sta page
                lda #0
                sta touring
                jmp drawPage
_done           rts

sparkleArt      .byte $10,$10,$38,$fe,$38,$10,$10
sparkleLines    = * - sparkleArt
sparkleRow      .byte 0,3,6,9,12,15,18
nameColumn      = 10
traitColumn     = 21
choiceLine      = panelRow+7
bestLine        = panelRow+9
choiceColumn    .byte 0,0,13,27
page            .byte 0
idleTime        .byte 0
touring         .byte 0                       ; The title shows its pages by itself.
pressed         .byte 0
hallPlace       .byte 0
helpIndex       .byte 0
placeColour     .byte yellowColour,whiteColour,whiteColour,lightGreyColour,lightGreyColour,greyColour,greyColour,greyColour
hallOffset      .for place := 0, place < hallEntries, place += 1
                .byte place*hallEntrySize
                .endfor
helpColour      .byte greenColour,purpleColour,whiteColour,0
                .byte yellowColour,whiteColour,greenColour,0
                .byte 3,greenColour,lightGreyColour,0
helpKind        .byte headKind,headKind,ringImage,0
                .byte goldImage,starImage,headKind,0
                .byte ghostImage,headKind,sleepKind,0

menuTexts       .byte panelRow+1,nameColumn-2,3
                .text "<",0
                .byte panelRow+1,nameColumn+8,3
                .text ">",0
                .byte choiceLine,1,14
                .text "TWO PLAYERS",0
                .byte choiceLine,14,14
                .text "HALL OF FAME",0
                .byte choiceLine,28,14
                .text "HOW TO PLAY",0
                .byte bestLine,11,greyColour
                .text "TOP RATED",0
                .byte 255
strengthTexts   .byte panelRow+3,nameColumn,lightGreyColour
                .text "STRENGTH",0
                .byte 255
lockedTexts     .byte panelRow+3,nameColumn,greyColour
                .byte lockGlyph
                .text " LOCKED",0
                .byte panelRow+1,traitColumn,lightGreyColour
                .text "BEAT",0
                .byte 255
hallTexts       .byte panelRow,4,whiteColour
                .text "   NAME RATE  AGAINST   POINTS",0
                .byte 255
helpLow         .byte <helpOne,<helpTwo,<helpThree
helpHigh        .byte >helpOne,>helpTwo,>helpThree
helpOne         .byte 15,8,whiteColour
                .text "THE RUNNER SCORES EVERY SECOND",0
                .byte 16,8,lightGreyColour
                .text "STAY CLOSE FOR X2 AND EVEN X4",0
                .byte 18,8,whiteColour
                .text "THE CHASER HUNTS THE HEAD",0
                .byte 19,8,lightGreyColour
                .text "A CATCH PAYS 15 AND COSTS 10",0
                .byte 21,8,whiteColour
                .text "THE RING MARKS THE CHASER",0
                .byte 22,8,lightGreyColour
                .text "IT WAITS WHILE THE RUNNER FLEES",0
                .byte 255
helpTwo         .byte 15,8,whiteColour
                .text "GOLD: 5 FOR RUNNER, 2 FOR CHASER",0
                .byte 16,8,lightGreyColour
                .text "IT GROWS TAILS THAT PAY LATER",0
                .byte 18,8,whiteColour
                .text "THE STAR PAYS 10",0
                .byte 19,8,lightGreyColour
                .text "AND FILLS YOUR BREATH AT ONCE",0
                .byte 21,8,whiteColour
                .text "BITE A TAIL TO CUT IT OFF",0
                .byte 22,8,lightGreyColour
                .text "TWO SEGMENTS: +1 YOU, -1 IT",0
                .byte 255
helpThree       .byte 15,8,whiteColour
                .text "THE GHOST HUNTS THE RUNNER",0
                .byte 16,8,lightGreyColour
                .text "ITS TOUCH FREEZES. LURE IT!",0
                .byte 18,8,whiteColour
                .text "HOLD FIRE TO SPRINT",0
                .byte 19,8,lightGreyColour
                .text "BREATH RETURNS WHILE YOU WALK",0
                .byte 21,8,whiteColour
                .text "RUN/STOP PAUSES, THEN Q QUITS",0
                .byte 22,8,lightGreyColour
                .text "ON THE LAST LEVEL ALL COUNTS X 2",0
                .byte 255
