; Working variables of the resident part. They live in system memory that neither the game nor the
; KERNAL's file routines need, which keeps them out of the program. The start clears both areas.

variableAreaSize = 89
        .virtual $0200               ; keyboard buffer of BASIC
variablesOne
        ; main.asm
previousKeys            .fill 1
loadDevice              .fill 1
unsaved                 .fill 1   ; The career differs from the saved file.
wins                    .fill 2   ; Matches between two people, packed decimal.
demoTime                .fill 2
        ; screen.asm
bigRow                  .fill 1
bigTarget               .fill 1
bigColumn               .fill 1
bigLine                 .fill 1
bigLetters              .fill 1
bigIndex                .fill 1
bigUpper                .fill 1
bigLower                .fill 1
statusNames             .fill 1   ; Set once the fixed parts are drawn.
        ; computer.asm
planBits                .fill 1
opposingPlayer          .fill 1
opponentNode            .fill 1
playerNode              .fill 1
separation              .fill 1
chosenEscapeNode        .fill 1
candidate               .fill 1
firstGoldDistance       .fill 1
goalOwner               .fill 1
prediction              .fill 1
predictionSteps         .fill 1
bestDistance            .fill 1
directionIndex          .fill 1
candidateNode           .fill 1
originNode              .fill 1
headNode                .fill 1   ; Tile of the other head.
escapeTarget            .fill 1   ; Best tile of the search for an escape so far.
sightLeft               .fill 1
sightWidth              .fill 1
sightBottom             .fill 1
sightRow                .fill 1
        ; sound.asm
padPhase                .fill 1
padLevel                .fill 1
effectHold              .fill 1   ; An effect has the voice of the lead.
effectWait              .fill 1   ; Ticks left of its current step.
effectPriority          .fill 1
effectSlide             .fill 1
musicOn                 .fill 1
chipTwo                 .fill 2   ; Address of a second SID, or zero.
        ; video.asm
popupTime               .fill 1
popupColour             .fill 1
popupPlayer             .fill 1
popupText               .fill 3
imageBase               .fill 1
spriteX                 .fill spriteCount+1
spriteY                 .fill spriteCount+1
framesPassed            .fill 1   ; Fields shown since the last tick, counted during a match.
        ; banner.asm
shine                   .fill 1
        ; scoring.asm
awardPoints             .fill 1
        ; serpents.asm and unpack.asm
savedMode               .fill 1
savedRival              .fill 1
        .cerror * > variablesOne+variableAreaSize, "the first area is full"
        .endvirtual
        .virtual $02a7               ; unused by the KERNAL
variablesTwo
        ; walls.asm
layoutBits              .fill 2
layoutIndex             .fill 1
savedPlayer             .fill 1
wallLeft                .fill 1
wallRight               .fill 1
rectangleIndex          .fill 1
rectangleRow            .fill 1
levelBudget             .fill 1
        ; movement.asm
stepCount               .fill 1
stepsMade               .fill 1
savedSpeed              .fill 1
cornerIndex             .fill 1
exhausted               .fill 2
slideFlag               .fill 2
        ; contact.asm
runnerIndex             .fill 1
biteAge                 .fill 1
biteRow                 .fill 1
biteLine                .fill 1
biteColumn              .fill 1
biteRightColumn         .fill 1
biteMask                .fill 1
biteLastMask            .fill 1
runnerInk               .fill 1
biteIndex               .fill 1
        ; catch.asm
catchTime               .fill 1
catchAward              .fill 1
catchLength             .fill 1
catchText               .fill 1
catchX                  .fill 1
catchY                  .fill 1
        ; navigation.asm
nodeCentreX             .fill 1
nodeCentreY             .fill 1
        ; strategy.asm
starAllowance           .fill 1
escapeRating            .fill 1
        ; relocation.asm
relocateIndex           .fill 1
originalX               .fill 1
originalY               .fill 1
candidateX              .fill 1
        ; gold.asm
goldTile                .fill 1
goldTries               .fill 1
goldSlot                .fill 1
pieceLimit              .fill 1
starRating              .fill 1
starTile                .fill 1
        ; ghost.asm
ghostRest               .fill 1   ; Ticks before it hunts again.
ghostX                  .fill 1
ghostY                  .fill 1
ghostHomeX              .fill 1   ; Where it goes while it rests.
ghostHomeY              .fill 1
threatX                 .fill 1   ; What a running rival flees from.
threatY                 .fill 1
ghostFraction           .fill 1
ghostFreeze             .fill 2
        ; serpents.asm
coverageDelta           .fill 1
stampPlayer             .fill 1
stampIndex              .fill 1
stampRow                .fill 1
stampRows               .fill 1
        ; unpack.asm
        .cerror * > variablesTwo+variableAreaSize, "the second area is full"
        .endvirtual
; The loader leaves the RAM below the game free. The start clears it.
        .virtual $0800
variablesThree
counterByte             .fill 1
counterBase             .fill 1
firstByte               .fill 1   ; Of a rectangle, from counterBase on.
fullByte                .fill 1
unitIndex               .fill 1
stampUnit               .fill 1
stampUnits              .fill 3
recountColumn           .fill 1
nearKnown               .fill 1   ; The sums below belong to this stamp.
nearLeft                .fill 1
recountLeft             .fill 1
nearCarry               .fill 1
countOnes               .fill 2   ; Sums of the stamps on twelve pixels, one bit each.
countTwos               .fill 2
countFours              .fill 2
columnShift             .fill 1
headStepX               .fill 2   ; The last step of each head: 255, 0 or 1.
headStepY               .fill 2
ghostStep               .fill 2
fineX                   .fill spriteCount+1 ; Half units of the sprites, 0 or 1.
fineY                   .fill spriteCount+1
animationTick           .fill 1
newStick                .fill 1   ; Joystick bits pressed since the last tick of a match.
bannerSkipped           .fill 1
songLoading             .fill 1   ; A song is being unpacked, flag 0 or 1.
soundPhase              .fill 1   ; Divides the frames of an NTSC machine, 0..5.
burstTime               .fill 1   ; Ticks left of a burst.
burstStep               .fill 1
burstSprite             .fill 1
burstBit                .fill 1   ; Its bit in the sprite registers, 0 without a burst.
burstPair               .fill 1   ; First of its two images.
burstColour             .fill 1
burstX                  .fill 1
burstY                  .fill 1
starFlight              .fill 1   ; Ticks until the star has arrived.
rectX                   .fill 1   ; The part of a stamp that is drawn or removed.
rectY                   .fill 1
rectWidth               .fill 1
rectHeight              .fill 1
restSlot                .fill 1
restLeft                .fill 3   ; What is left of the last stamp of both serpents and of a cut tail.
restTop                 .fill 3
restWidth               .fill 3
restHeight              .fill 3
tailStepX               .fill 1
tailStepY               .fill 1
savedOwner              .fill 1
savedIndex              .fill 1
cellColour              .fill 1
cellRow                 .fill 1
cellLine                .fill 1
cellCorner              .fill 1
otherLight              .fill 1
drawSlot                .fill 1   ; Window of the change: 0 and 1 heads, 2 and 3 tails, 4 a cut tail.
shapeChanged            .fill 1
        ; look.asm
windowOwner             .fill 1
newLeft                 .fill 1
newTop                  .fill 1
newRight                .fill 1
newBottom               .fill 1
paintTurn               .fill 1
paintLimit              .fill 1
paintSlot               .fill 1
lookPlayer              .fill 1
lookFirst               .fill 1
lookColumn              .fill 1   ; Column of bytes, 0..39.
lookTop                 .fill 1
lookRows                .fill 1
lookRow                 .fill 1
lookBoth                .fill 1
lookColour              .fill 1
lookLight               .fill 1
lookInk                 .fill 1
lightColours            .fill 2
lightShown              .fill 2
        ; rounds.asm
round                   .fill 1   ; Round from 1 on in packed decimal.
chosenRival             .fill 1
pace                    .fill 1   ; Ticks of 256 in which a computer moves.
paceCount               .fill 2
fieldShake              .fill 1   ; Horizontal scroll of the field, 0..7 pixels.
arenaStart              .fill 1   ; Arena of round 1.
tour                    .fill 1   ; Arena in which the next climb starts.
planMissed              .fill 1   ; Set when a computer had no time for its plan.
turnWinner              .fill 1
burstOwner              .fill 1   ; Index of the serpent that bursts.
sweepPlace              .fill 1   ; Next stamp to look at, counted from the tail.
sweepLeft               .fill 1
burstWaits              .fill 1   ; Set while an earlier bite is erased first.
turnChaser              .fill 1   ; Who chased in the turn that has just ended.
        ; paint.asm
arena                   .fill 1   ; Index of the current arena.
arenaRecord
arenaRows               .fill 22  ; Mirrored rows.
arenaTheme              .fill 1
arenaWall               .fill 1   ; Dark and middle colour.
arenaLight              .fill 1   ; Light colour and the floor's.
arenaName               .fill 8
        .cerror * - arenaRecord != arenaSize, "the record differs from layouts.asm"
floorCells              .fill 32
revealColumn            .fill 1
shineColumn             .fill 1
wallPair                .fill 1
wallInk                 .fill 1
floorPair               .fill 1
floorInk                .fill 1
themeBuffer             .fill 192 ; Cells of the current theme.
        ; sound.asm
effectPointer           .fill 2   ; Next step of the effect.
effectKey               .fill 1   ; Semitones from A minor to the key of the song.
effectFrequencyLow      .fill 3
effectFrequencyHigh     .fill 3
previousMusicKey        .fill 1
musicHeld               .fill 1   ; The song stands still.
musicOpen               .fill 1   ; How far the bass filter is opened by the chase.
jingleTime              .fill 1   ; Ticks left of an intro or a jingle.
jinglePlays             .fill 1   ; 0 an intro, which leads into its song, $c0-$c3 a jingle to start, else a jingle.
        ; player.asm
resumeStep              .fill 3   ; Places in the lists of bars where the song goes on.
resumeKey               .fill 3
songShift               .fill 1   ; Semitones that are added to every note.
activeHeader            .fill activeHeaderSize
playerState
rowTick                 .fill 1   ; Ticks left of the row.
rowHalf                 .fill 1
leadMuted               .fill 1   ; The lead waits for its next note after an effect.
cutoff                  .fill 1
cutoffFall              .fill 1
cutoffFloor             .fill 1
rowsLeft                .fill 3
orderStep               .fill 3
barLow                  .fill 3
barHigh                 .fill 3
barStep                 .fill 3
noteRows                .fill 3
nextKind                .fill 3
nextNote                .fill 3
nextHit                 .fill 3
nextRows                .fill 3
voiceKey                .fill 3
voiceNote               .fill 3
voiceInstrument         .fill 3
voiceChord              .fill 3
voiceGate               .fill 3
voiceWave               .fill 3
voiceAttack             .fill 3
voiceSustain            .fill 3
waveStep                .fill 3
waveAfter               .fill 3
chordStep               .fill 3
slideLeft               .fill 3
vibratoWait             .fill 3
vibratoStep             .fill 3
pulseWidth              .fill 3
pulseSpeed              .fill 3
frequencyLow            .fill 3
frequencyHigh           .fill 3
playerStateEnd
variablesEnd
        .endvirtual
