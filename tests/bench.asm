; Optional VICE observer. The normal build omits the code and its state.
; Sampling here avoids a monitor round trip on every game frame.

; Clear match statistics and enable computer control for both sides.
; In: initial match state. Out: initialized observer counters.
; Clobbers: A, X.
beginObservation
                lda #0
                ldx #observationEnd-observation-1
-               sta observation,x
                dex
                bpl -
                lda #1
                sta computerControlled
                sta observedChaser
                rts

; Sample one completed logic tick of the match.
; In: match state and last observation.
; Out: role lengths, lead changes and largest paid bite recorded.
; Clobbers: A, X, Y.
observeFrame
                lda openingLevel
                beq +
                rts
+
                inc roleFramesLow
                bne +
                inc roleFramesHigh
+               lda chaser
                cmp observedChaser
                beq _score
                sta observedChaser
                ldy observedTags
                cpy #64
                bcs _score
                lda roleFramesLow
                sta roleTimesLow,y
                lda roleFramesHigh
                sta roleTimesHigh,y
                inc observedTags
                lda #0
                sta roleFramesLow
                sta roleFramesHigh
_score          lda scoreHundreds
                cmp scoreHundreds+1
                bne +
                lda score
                cmp score+1
+               beq _tied
                lda #1
                bcs +
                lda #2
+               ldx levelIndex
                cpx #lastLevel
                bne _recordLeadChange
                ldx levelElapsed
                cpx #34
                bne _recordLeadChange
                ldx framesToSecond
                cpx #50
                bne _recordLeadChange
                sta lateLead
_recordLeadChange
                ldx observedLead
                beq _lead
                cmp observedLead
                beq _lead
                inc leadChanges
_lead           sta observedLead
_tied           lda biteCount
                cmp observedBites
                beq _done
                sta observedBites
                ldx chaser
                lda lastBiteAward
                cmp largestBite,x
                bcc _done
                sta largestBite,x
_done           rts

observation
observedChaser .byte 0
observedLead .byte 0
lateLead .byte 0
leadChanges .byte 0
observedTags .byte 0
observedBites .byte 0
roleFramesLow .byte 0
roleFramesHigh .byte 0
largestBite .fill 2,0
observationEnd
roleTimesLow .fill 64,0
roleTimesHigh .fill 64,0
