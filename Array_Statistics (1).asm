.MODEL SMALL                    ; small memory model
.STACK 200H                     ; 512-byte stack

SHOW MACRO msg                  ; macro to print a string
    MOV DX, OFFSET msg          ; DX = address of string
    MOV AH, 9                   ; DOS print-string function
    INT 21H                     ; call DOS
ENDM                            ; end of macro

RES MACRO msg                   ; macro: print and record a result
    PUSH SI                     ; save SI
    MOV SI, OFFSET msg          ; SI = string address
    CALL LOGSTR                 ; print and record it
    POP SI                      ; restore SI
ENDM                            ; end of macro

.DATA                           ; data segment
arr   DW 50 DUP(?)              ; original array
srt   DW 50 DUP(?)              ; sorted copy
sz    DW ?                      ; declared size
n     DW 0                      ; elements actually entered
num   DW ?                      ; number being typed
digs  DW ?                      ; count of digits typed
negf  DB ?                      ; 1 = typed number is negative
term  DB ?                      ; key that ended the number
sorted DB 0                     ; 1 = sorted copy exists
ordr  DB ?                      ; sort order choice
ch1   DB ?                      ; menu choice
minv  DW ?                      ; minimum value
maxv  DW ?                      ; maximum value
mini  DW ?                      ; index of minimum
maxi  DW ?                      ; index of maximum
hist  DB 2000 DUP(?)            ; saved results text
hlen  DW 0                      ; bytes saved
logf  DB 0                      ; 1 = record printed characters
used  DB 0                      ; 1 = sorted array was used
m_tag  DB ' (sorted)$'          ; tag for sorted array
m_eq   DB ' = $'                ; equals sign
m_all  DB '=== ALL RESULTS ===$'; summary title
m_key  DB 13,10,'Press any key...$'; pause message
m_size DB 13,10,'Enter array size (1-50): $'
m_elem DB 13,10,'Enter elements (SPACE = next, ENTER = finish):',13,10,'$'
m_bad  DB 13,10,'Invalid input!$'
m_menu DB 13,10,13,10,'--- ARRAY STATISTICS ---',13,10
       DB '1. Sort',13,10                     ; menu line 1
       DB '2. Minimum',13,10                  ; menu line 2
       DB '3. Maximum',13,10                  ; menu line 3
       DB '4. Average',13,10                  ; menu line 4
       DB '5. Count',13,10                    ; menu line 5
       DB '6. Divisible by a number',13,10    ; menu line 6
       DB '7. Reverse',13,10                  ; menu line 7
       DB '8. Occurrences',13,10              ; menu line 8
       DB '9. Index of Min/Max',13,10         ; menu line 9
       DB 'Choose (ENTER = exit): $'       ; prompt
m_src  DB 13,10,'Use 1.Original or 2.Sorted array? $'
m_ord  DB 13,10,'1.Ascending  2.Descending: $'
m_srt  DB 13,10,'Sorted array: $'
m_min  DB 13,10,'Minimum = $'
m_max  DB 13,10,'Maximum = $'
m_avg  DB 13,10,'Average = $'
m_cnt  DB 13,10,'Count = $'
m_div  DB 13,10,'Divide by: $'
m_dres DB 13,10,'Divisible by $'
m_rev  DB 13,10,'Reversed array: $'
m_val  DB 13,10,'Value to search: $'
m_occ  DB 13,10,'Occurrences of $'
m_imin DB 13,10,'Index of Min (from 0) = $'
m_imax DB 13,10,'Index of Max (from 0) = $'
m_bye  DB 13,10,'Goodbye!$'

.CODE                           ; code segment
MAIN PROC                       ; program starts here
    MOV AX, @DATA               ; get data segment address
    MOV DS, AX                  ; load it into DS
ASKSIZE:
    SHOW m_size                 ; ask for size
    CALL READNUM                ; AX = size typed
    CMP AX, 1                   ; smaller than 1?
    JL BADSIZE                  ; yes, reject
    CMP AX, 50                  ; bigger than 50?
    JG BADSIZE                  ; yes, reject
    MOV sz, AX                  ; save size
    SHOW m_elem                 ; ask for elements
    MOV SI, OFFSET arr          ; SI points to array start
INPUT:
    CALL READNUM                ; read one element
    CMP digs, 0                 ; no digits typed?
    JE NOSTORE                  ; then store nothing
    MOV [SI], AX                ; store element
    ADD SI, 2                   ; next slot (word = 2 bytes)
    INC n                       ; one more element
NOSTORE:
    MOV AX, n                   ; AX = entered count
    CMP AX, sz                  ; array full?
    JE MENU                     ; yes, stop input
    CMP term, 13                ; ENTER pressed?
    JNE INPUT                   ; no, keep reading
    CMP n, 0                    ; nothing entered yet?
    JE INPUT                    ; need at least one element
    JMP MENU                    ; go to menu
BADSIZE:
    SHOW m_bad                  ; error message
    JMP ASKSIZE                 ; ask again

MENU:
    CALL ENDRES                 ; close the previous result
    SHOW m_menu                 ; show options
    CALL GETKEY                 ; AL = key pressed
    CMP AL, 13                  ; ENTER?
    JNE CHECK                   ; no, check the choice
    JMP QUIT                    ; yes, exit (near jump)
CHECK:
    SUB AL, '1'                 ; keys 1-9 become 0-8
    CMP AL, 8                   ; not a key from 1 to 9?
    JA MENU                     ; invalid, show menu again
    MOV used, 0                 ; assume original array
    MOV ch1, AL                 ; save choice
    MOV SI, OFFSET arr          ; default: original array
    CMP sorted, 1               ; sorted before?
    JNE C0                      ; no, skip question
    SHOW m_src                  ; ask which array
    CALL GETKEY                 ; read answer
    CMP AL, '2'                 ; sorted chosen?
    JNE C0                      ; no, keep original
    MOV SI, OFFSET srt          ; use sorted array
    CMP ch1, 0                  ; sorting needs no tag
    JE C0                       ; skip
    MOV used, 1                 ; remember sorted was used
C0: CMP ch1, 0                  ; sort?
    JNE C1                      ; no, next
    CALL SORTARR                ; sort it
    JMP MENU                    ; back to menu
C1: CMP ch1, 1                  ; minimum?
    JNE C2                      ; no, next
    CALL MINMAX                 ; find min and max
    RES m_min                   ; label
    MOV AX, minv                ; value to print
    CALL PRINTNUM               ; print it
    JMP MENU                    ; back to menu
C2: CMP ch1, 2                  ; maximum?
    JNE C3                      ; no, next
    CALL MINMAX                 ; find min and max
    RES m_max                   ; label
    MOV AX, maxv                ; value to print
    CALL PRINTNUM               ; print it
    JMP MENU                    ; back to menu
C3: CMP ch1, 3                  ; average?
    JNE C4                      ; no, next
    CALL AVERAGE                ; compute and print
    JMP MENU                    ; back to menu
C4: CMP ch1, 4                  ; count?
    JNE C5                      ; no, next
    RES m_cnt                   ; label
    MOV AX, n                   ; number of elements
    CALL PRINTNUM               ; print it
    JMP MENU                    ; back to menu
C5: CMP ch1, 5                  ; divisible?
    JNE C6                      ; no, next
    CALL DIVIS                  ; count divisible elements
    JMP MENU                    ; back to menu
C6: CMP ch1, 6                  ; reverse?
    JNE C7                      ; no, next
    RES m_rev                   ; label
    MOV BX, n                   ; BX = count
    DEC BX                      ; last index
    SHL BX, 1                   ; index * 2 = byte offset
    ADD BX, SI                  ; address of last element
    MOV DI, -2                  ; step backwards
    CALL PRINTARR               ; print reversed
    JMP MENU                    ; back to menu
C7: CMP ch1, 7                  ; occurrences?
    JNE C8                      ; no, next
    CALL OCCUR                  ; linear search
    JMP MENU                    ; back to menu
C8: CALL MINMAX                 ; option 9: find positions
    RES m_imin                  ; label
    MOV AX, mini                ; min index
    CALL PRINTNUM               ; print it
    RES m_imax                  ; label
    MOV AX, maxi                ; max index
    CALL PRINTNUM               ; print it
    JMP MENU                    ; back to menu
QUIT:
    CALL REPORT                 ; show all saved results
    SHOW m_bye                  ; farewell
    MOV AH, 4CH                 ; DOS exit function
    INT 21H                     ; return to DOS
MAIN ENDP                       ; end of main

GETKEY PROC                     ; read one key with echo
    MOV AH, 1                   ; DOS input function
    INT 21H                     ; AL = character
    RET                         ; return
GETKEY ENDP

PUTCH PROC                      ; print DL, record if logf = 1
    PUSH AX                     ; save AX
    PUSH BX                     ; save BX
    CMP logf, 1                 ; recording?
    JNE PSHOW                   ; no
    MOV BX, hlen                ; next free position
    CMP BX, 2000                ; buffer full?
    JAE PSHOW                   ; yes, only print
    MOV hist[BX], DL            ; save character
    INC hlen                    ; one more byte
PSHOW:
    MOV AH, 2                   ; DOS output function
    INT 21H                     ; print it
    POP BX                      ; restore BX
    POP AX                      ; restore AX
    RET                         ; return
PUTCH ENDP

LOGSTR PROC                     ; print $-string at SI and record
    MOV logf, 1                 ; recording on
LS: MOV DL, [SI]                ; load character
    CMP DL, '$'                 ; end of string?
    JE LSEND                    ; yes
    CALL PUTCH                  ; print and save
    INC SI                      ; next character
    JMP LS                      ; repeat
LSEND:
    RET                         ; return
LOGSTR ENDP

ENDRES PROC                     ; finish a recorded result
    CMP logf, 1                 ; was a result recorded?
    JNE ER2                     ; no
    CMP used, 1                 ; from sorted array?
    JNE ER1                     ; no
    RES m_tag                   ; add (sorted)
ER1: MOV logf, 0                ; recording off
ER2: RET                        ; return
ENDRES ENDP

REPORT PROC                     ; replay every saved result
    MOV AX, 3                   ; text mode 80x25
    INT 10H                     ; clears the screen
    SHOW m_all                  ; title
    MOV SI, 0                   ; position in buffer
    MOV CX, 0                   ; lines on screen
RP: CMP SI, hlen                ; all shown?
    JAE RPEND                   ; yes
    MOV DL, hist[SI]            ; saved character
    CMP DL, 10                  ; new line?
    JNE RPOUT                   ; no
    INC CX                      ; count line
    CMP CX, 20                  ; screen nearly full?
    JB RPOUT                    ; no
    SHOW m_key                  ; pause
    MOV AH, 7                   ; wait for key, no echo
    INT 21H                     ; read it
    MOV CX, 0                   ; restart line count
    MOV DL, 10                  ; restore new line
RPOUT:
    CALL PUTCH                  ; print character
    INC SI                      ; next one
    JMP RP                      ; repeat
RPEND:
    RET                         ; return
REPORT ENDP

READNUM PROC                    ; returns AX = number, term = end key
    MOV num, 0                  ; clear value
    MOV digs, 0                 ; clear digit count
    MOV negf, 0                 ; assume positive
RD: CALL GETKEY                 ; read a key
    CMP AL, 13                  ; ENTER?
    JE REND                     ; number finished
    CMP AL, ' '                 ; SPACE?
    JE REND                     ; number finished
    CMP AL, 8                   ; BACKSPACE?
    JE RBACK                    ; erase a character
    CMP AL, '-'                 ; minus sign?
    JNE RDIG                    ; no, check digit
    CMP digs, 0                 ; only valid before digits
    JNE RD                      ; otherwise ignore
    MOV negf, 1                 ; mark negative
    JMP RD                      ; next key
RDIG:
    CMP AL, '0'                 ; below '0'?
    JB RD                       ; ignore
    CMP AL, '9'                 ; above '9'?
    JA RD                       ; ignore
    SUB AL, '0'                 ; ASCII to digit
    MOV AH, 0                   ; AX = digit
    MOV CX, AX                  ; keep digit in CX
    MOV AX, num                 ; old value
    MOV DX, 10                  ; multiplier
    MUL DX                      ; value * 10
    ADD AX, CX                  ; + new digit
    MOV num, AX                 ; save value
    INC digs                    ; one more digit
    JMP RD                      ; next key
RBACK:
    MOV DL, ' '                 ; overwrite with space
    CALL PUTCH                  ; print it
    MOV DL, 8                   ; move cursor back
    CALL PUTCH                  ; print it
    CMP digs, 0                 ; any digit left?
    JE RSIGN                    ; no, remove minus
    MOV AX, num                 ; current value
    MOV DX, 0                   ; clear high word
    MOV CX, 10                  ; divisor
    DIV CX                      ; drop last digit
    MOV num, AX                 ; save value
    DEC digs                    ; one digit fewer
    JMP RD                      ; next key
RSIGN:
    MOV negf, 0                 ; cancel minus sign
    JMP RD                      ; next key
REND:
    MOV term, AL                ; remember end key
    MOV AX, num                 ; result
    CMP negf, 0                 ; negative?
    JE ROUT                     ; no
    NEG AX                      ; make it negative
ROUT:
    RET                         ; return
READNUM ENDP

PRINTNUM PROC                   ; print signed number in AX
    MOV BX, 10                  ; base 10
    MOV CX, 0                   ; digit counter
    CMP AX, 0                   ; negative?
    JGE PDIV                    ; no
    PUSH AX                     ; save number
    MOV DL, '-'                 ; minus sign
    CALL PUTCH                  ; print it
    POP AX                      ; restore number
    NEG AX                      ; make positive
PDIV:
    MOV DX, 0                   ; clear high word
    DIV BX                      ; DX = last digit
    PUSH DX                     ; save digit (reverse order)
    INC CX                      ; count it
    CMP AX, 0                   ; more digits?
    JNE PDIV                    ; yes
PPOP:
    POP DX                      ; get digit
    ADD DL, '0'                 ; to ASCII
    CALL PUTCH                  ; print it
    LOOP PPOP                   ; until all printed
    RET                         ; return
PRINTNUM ENDP

PRINTARR PROC                   ; BX = start address, DI = step
    MOV CX, n                   ; loop n times
PA: PUSH CX                     ; save loop counter
    PUSH BX                     ; save address
    MOV AX, [BX]                ; load element
    CALL PRINTNUM               ; print it
    MOV DL, ' '                 ; separator
    CALL PUTCH                  ; print space
    POP BX                      ; restore address
    POP CX                      ; restore counter
    ADD BX, DI                  ; move to next element
    LOOP PA                     ; repeat
    RET                         ; return
PRINTARR ENDP

SORTARR PROC                    ; bubble sort SI array into srt
    SHOW m_ord                  ; ask order
    CALL GETKEY                 ; read choice
    MOV ordr, AL                ; save it
    MOV CX, n                   ; copy n elements
    MOV DI, OFFSET srt          ; destination
CPY:
    MOV AX, [SI]                ; read source
    MOV [DI], AX                ; write copy
    ADD SI, 2                   ; next source
    ADD DI, 2                   ; next destination
    LOOP CPY                    ; repeat
    MOV CX, n                   ; passes = n - 1
    DEC CX                      ; subtract one
    JZ SDONE                    ; one element: already sorted
PASS:
    PUSH CX                     ; save pass counter
    MOV DI, OFFSET srt          ; start of array
CMPR:
    MOV AX, [DI]                ; current element
    CMP ordr, '2'               ; descending?
    JE DESC                     ; yes
    CMP AX, [DI+2]              ; ascending compare
    JLE NOSWAP                  ; already in order
    JMP SWAP                    ; else swap
DESC:
    CMP AX, [DI+2]              ; descending compare
    JGE NOSWAP                  ; already in order
SWAP:
    XCHG AX, [DI+2]             ; AX <-> next element
    MOV [DI], AX                ; store into current
NOSWAP:
    ADD DI, 2                   ; next pair
    LOOP CMPR                   ; inner loop
    POP CX                      ; restore pass counter
    LOOP PASS                   ; outer loop
SDONE:
    MOV sorted, 1               ; sorted copy now exists
    RES m_srt                   ; label
    MOV BX, OFFSET srt          ; start of sorted array
    MOV DI, 2                   ; step forwards
    CALL PRINTARR               ; print it
    RET                         ; return
SORTARR ENDP

MINMAX PROC                     ; find min, max and indexes
    MOV AX, [SI]                ; first element
    MOV minv, AX                ; initial min
    MOV maxv, AX                ; initial max
    MOV mini, 0                 ; min index
    MOV maxi, 0                 ; max index
    MOV CX, n                   ; loop counter
    MOV BX, 0                   ; current index
MM: MOV AX, [SI]                ; load element
    CMP AX, minv                ; smaller than min?
    JGE NOTMIN                  ; no
    MOV minv, AX                ; new min
    MOV mini, BX                ; its index
NOTMIN:
    CMP AX, maxv                ; larger than max?
    JLE NOTMAX                  ; no
    MOV maxv, AX                ; new max
    MOV maxi, BX                ; its index
NOTMAX:
    ADD SI, 2                   ; next element
    INC BX                      ; next index
    LOOP MM                     ; repeat
    RET                         ; return
MINMAX ENDP

AVERAGE PROC                    ; mean with 2 decimal places
    RES m_avg                   ; label
    MOV CX, n                   ; loop counter
    MOV BX, 0                   ; sum low word
    MOV DI, 0                   ; sum high word
ADDUP:
    MOV AX, [SI]                ; load element
    CWD                         ; sign-extend to DX:AX
    ADD BX, AX                  ; add low words
    ADC DI, DX                  ; add high words + carry
    ADD SI, 2                   ; next element
    LOOP ADDUP                  ; repeat
    CMP DI, 0                   ; sum negative?
    JGE APOS                    ; no
    NEG DI                      ; negate 32-bit sum DI:BX
    NEG BX                      ; negate low word
    SBB DI, 0                   ; apply borrow
    MOV DL, '-'                 ; minus sign
    CALL PUTCH                  ; print it
APOS:
    MOV AX, BX                  ; dividend low
    MOV DX, DI                  ; dividend high
    DIV n                       ; AX = quotient, DX = remainder
    PUSH DX                     ; save remainder
    CALL PRINTNUM               ; print whole part
    MOV DL, '.'                 ; decimal point
    CALL PUTCH                  ; print it
    POP AX                      ; remainder
    MOV DX, 100                 ; for 2 decimals
    MUL DX                      ; remainder * 100
    DIV n                       ; AX = decimals (0-99)
    AAM                         ; AH = tens, AL = ones
    ADD AX, 3030H               ; both to ASCII
    PUSH AX                     ; save digits
    MOV DL, AH                  ; tens digit
    CALL PUTCH                  ; print it
    POP AX                      ; restore digits
    MOV DL, AL                  ; ones digit
    CALL PUTCH                  ; print it
    RET                         ; return
AVERAGE ENDP

DIVIS PROC                      ; count elements divisible by x
    SHOW m_div                  ; ask divisor
    CALL READNUM                ; AX = divisor
    CMP AX, 0                   ; zero?
    JE DBAD                     ; cannot divide by zero
    MOV num, AX                 ; keep typed divisor
    CMP AX, -1                  ; -1 could overflow IDIV
    JNE DGO                     ; other values are fine
    MOV AX, 1                   ; same result as 1
DGO:
    MOV BX, AX                  ; BX = divisor
    MOV CX, n                   ; loop counter
    MOV DI, 0                   ; result counter
DL1:
    MOV AX, [SI]                ; load element
    CWD                         ; sign-extend
    IDIV BX                     ; DX = remainder
    CMP DX, 0                   ; divisible?
    JNE DNEXT                   ; no
    INC DI                      ; count it
DNEXT:
    ADD SI, 2                   ; next element
    LOOP DL1                    ; repeat
    RES m_dres                  ; label
    MOV AX, num                 ; divisor
    CALL PRINTNUM               ; print it
    RES m_eq                    ; equals
    MOV AX, DI                  ; result
    CALL PRINTNUM               ; print it
    RET                         ; return
DBAD:
    SHOW m_bad                  ; error message
    RET                         ; return
DIVIS ENDP

OCCUR PROC                      ; linear search and count
    SHOW m_val                  ; ask value
    CALL READNUM                ; AX = value
    MOV CX, n                   ; loop counter
    MOV DI, 0                   ; match counter
SRCH:
    CMP [SI], AX                ; element equals value?
    JNE SNEXT                   ; no
    INC DI                      ; count match
SNEXT:
    ADD SI, 2                   ; next element
    LOOP SRCH                   ; repeat
    RES m_occ                   ; label
    MOV AX, num                 ; searched value
    CMP negf, 0                 ; negative?
    JE OPOS                     ; no
    NEG AX                      ; restore sign
OPOS:
    CALL PRINTNUM               ; print it
    RES m_eq                    ; equals
    MOV AX, DI                  ; result
    CALL PRINTNUM               ; print it
    RET                         ; return
OCCUR ENDP
END MAIN                        ; entry point
