; Describe the eight computer players. All of them obey the same rules as a person.
; They differ in reaction, nerve, breath management and above all in what they go for.

rivalCount      = 8
rivalNames      .text "   WORMY","  MAGPIE"," NIBBLER","  SLINKY","   VIPER","    JINX","   COBRA","   HYDRA"
rivalTraits     .text " SLOW AND SLEEPY"
                .text "  HOARDS GOLD   "
                .text "  EATS TAILS    "
                .text " HARD TO CATCH  "
                .text " NEVER LETS GO  "
                .text " CUTS YOU OFF   "
                .text "BREATHLESS SPEED"
                .text "  MASTER OF ALL "
rivalColour     .byte purpleColour,14,8,15,10,4,8,10
; How strong each rival is, in packed decimal hundreds. The rating of a match builds on it.
rivalStrength   .byte $06,$08,$10,$12,$14,$16,$18,$20

; Ticks before a chaser or a runner changes its goal.
reaction        .byte 30,22,13,9,3,6,2,2
fleeDelay       .byte 50,32,14,12,12,8,5,4
; Deliberate pauses: rest while the masked tick counter is below the gap.
hesitateMask    .byte 7,15,15,15,15,15,15,15
hesitateGap     .byte 2,3,2,1,0,0,0,0
; Heads closer than this: spend breath, and step away tile by tile. Matches of simulated players show
; that short bursts catch more often than an early sprint, which leaves no breath for the last metres.
sprintNear      .byte 26,34,40,48,36,40,36,36
escapeNear      .byte 14,16,20,26,24,28,32,32
; Four equally likely plans, two bits each. Chase: 0 head, 1 cut off, 2 gold, 3 tail.
chasePlans      .byte %10001000,%10001000,%11001100,%00100001,%00000000,%01010001,%00010001,%00010001
; Run: 0 gold when safe, 1 landmark, 2 double back, 3 risky gold.
runPlans        .byte %11001000,%11110000,%00001100,%01010101,%00010000,%01000010,%00000100,%00010000
; How much later than the opponent a chaser, or sooner a runner, may reach the star.
starChase       .byte 0,20,0,6,0,12,10,14
starRun         .byte 0,256-2,0,256-14,256-14,256-10,256-10,256-8
; Skills: bit 0 takes clear diagonals on any plan, bit 1 protects a long tail,
; bit 2 hunts tails only when they are much nearer than the head.
rivalSkills     .byte 0,0,0,3,1,7,7,7
