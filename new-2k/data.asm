; VIC and SID initial values, followed by sprite metadata and screen text.
vicInitialValues     .fill 17,0
        .byte $1b,0,0,0,$1f,8,0,$12,0,0,0,$1f,0,0,0,0,0,0,0,0,0,0,0
        .fill 7,0
bodySpritePointers  .byte $84,$85,$86,$87
directionLimit   .byte fieldMinY,fieldMaxY,fieldMinX,fieldMaxX
directionDelta   .byte $fe,2,$ff,1
directionBit     .byte stickUp,stickDown,stickLeft,stickRight
spawnX  .byte 60,110
spawnY  .byte 72,newGameY
halfSpriteYOffset    .byte 0,96
halfSpritePositionEnd    .byte bodyPositionBytes,halfSpriteBytes+bodyPositionBytes
sharedColourOne    .byte redColour,redColour,lightBlueColour,lightBlueColour
sharedColourTwo    .byte lightRedColour,lightRedColour,cyanColour,cyanColour
markerColours .byte lightBlueColour,lightBlueColour,lightRedColour,lightRedColour
scoreAddressLow .byte <(screenRam+scoreColumn),<(screenRam+bottomScoreRow*screenWidth+scoreColumn)
scoreAddressHigh .byte >(screenRam+scoreColumn),>(screenRam+bottomScoreRow*screenWidth+scoreColumn)
statusText   .text " ON THE RUN             JOY2:1P JOY1:2P "
        .cerror *-statusText != matchTextOffset, "Title row must fill one screen line"
        .text format(" TIME %02d           LEVEL 1              ", matchSeconds)
        .cerror *-statusText != resultTextOffset, "Match row must fill one screen line"
        .text "   PLAYER 1 WINS         PRESS FIRE     "
        .cerror *-statusText != resultTextOffset+screenWidth, "Result row must fill one screen line"
drawText    .text "  DRAW "
topScoreText    .text " PLAYER 1 000                           "
