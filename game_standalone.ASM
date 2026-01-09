; ============================================================================
; JOGO SIMPLES EM ASSEMBLY PARA WINDOWS - VERSÃO ULTRA-SIMPLES
; Esquiva os obstáculos que caem!
; Controles: Seta Esquerda/Direita para mover, ESC para sair
; 
; ESTA VERSÃO NÃO USA STRUCTS - MÁXIMA COMPATIBILIDADE!
; ============================================================================

format PE GUI 4.0
entry start

; ============================================================================
; CONSTANTES DO WINDOWS
; ============================================================================
WS_OVERLAPPED       = 0x00000000
WS_CAPTION          = 0x00C00000
WS_SYSMENU          = 0x00080000
WS_THICKFRAME       = 0x00040000
WS_MINIMIZEBOX      = 0x00020000
WS_MAXIMIZEBOX      = 0x00010000
WS_OVERLAPPEDWINDOW = WS_OVERLAPPED or WS_CAPTION or WS_SYSMENU or WS_THICKFRAME or WS_MINIMIZEBOX or WS_MAXIMIZEBOX

CS_VREDRAW          = 0x0001
CS_HREDRAW          = 0x0002
CS_OWNDC            = 0x0020

SW_SHOWNORMAL       = 1

WM_CREATE           = 0x0001
WM_DESTROY          = 0x0002
WM_PAINT            = 0x000F
WM_KEYDOWN          = 0x0100
WM_TIMER            = 0x0113

VK_ESCAPE           = 0x1B
VK_LEFT             = 0x25
VK_RIGHT            = 0x27

COLOR_WINDOW        = 5
IDI_APPLICATION     = 32512
IDC_ARROW           = 32512
CW_USEDEFAULT       = 0x80000000

TRANSPARENT         = 1
DEFAULT_CHARSET     = 1
OUT_DEFAULT_PRECIS  = 0
CLIP_DEFAULT_PRECIS = 0
DEFAULT_QUALITY     = 0
DEFAULT_PITCH       = 0
FF_DONTCARE         = 0
FW_BOLD             = 700

SRCCOPY             = 0x00CC0020
FALSE               = 0
TRUE                = 1

; Constantes do jogo
WINDOW_WIDTH    = 640
WINDOW_HEIGHT   = 480
PLAYER_SIZE     = 30
OBSTACLE_WIDTH  = 40
OBSTACLE_HEIGHT = 40
PLAYER_SPEED    = 8
OBSTACLE_SPEED  = 4
TIMER_ID        = 1
TIMER_INTERVAL  = 16

; ============================================================================
; DADOS
; ============================================================================
section '.data' data readable writeable

    ClassName       db 'GameWindowClass',0
    WindowName      db 'Jogo Assembly - Esquiva os Obstaculos!',0
    
    ; Estado do jogo
    playerX         dd WINDOW_WIDTH / 2
    playerY         dd WINDOW_HEIGHT - 80
    obstacleX       dd WINDOW_WIDTH / 2
    obstacleY       dd 0
    score           dd 0
    gameOver        dd 0
    
    scoreText       db 'Pontos: ',0
    gameOverText    db 'GAME OVER! Pressione R para reiniciar',0
    
    ; Handles
    hInstance       dd ?
    hWnd            dd ?
    hdc             dd ?
    hdcMem          dd ?
    hBitmap         dd ?
    hOldBitmap      dd ?
    
    ; WNDCLASSEX (48 bytes)
    wc_cbSize        dd 48
    wc_style         dd ?
    wc_lpfnWndProc   dd ?
    wc_cbClsExtra    dd 0
    wc_cbWndExtra    dd 0
    wc_hInstance     dd ?
    wc_hIcon         dd ?
    wc_hCursor       dd ?
    wc_hbrBackground dd ?
    wc_lpszMenuName  dd 0
    wc_lpszClassName dd ?
    wc_hIconSm       dd 0
    
    ; MSG (28 bytes)
    msg_hwnd    dd ?
    msg_message dd ?
    msg_wParam  dd ?
    msg_lParam  dd ?
    msg_time    dd ?
    msg_pt_x    dd ?
    msg_pt_y    dd ?
    
    ; PAINTSTRUCT (64 bytes)
    ps_hdc       dd ?
    ps_fErase    dd ?
    ps_rcPaint   rd 4
    ps_fRestore  dd ?
    ps_fIncUpdate dd ?
    ps_rgbReserved rb 32
    
    ; RECT (16 bytes)
    rect_left   dd ?
    rect_top    dd ?
    rect_right  dd ?
    rect_bottom dd ?

; ============================================================================
; CÓDIGO
; ============================================================================
section '.code' code readable executable

start:
    push    0
    call    [GetModuleHandle]
    mov     [hInstance], eax
    call    WinMain
    push    eax
    call    [ExitProcess]

; ============================================================================
; WINMAIN
; ============================================================================
WinMain:
    push    ebp
    mov     ebp, esp
    sub     esp, 16
    
    ; Configurar WNDCLASSEX
    mov     [wc_style], CS_HREDRAW or CS_VREDRAW or CS_OWNDC
    mov     [wc_lpfnWndProc], WndProc
    mov     eax, [hInstance]
    mov     [wc_hInstance], eax
    
    push    IDI_APPLICATION
    push    0
    call    [LoadIcon]
    mov     [wc_hIcon], eax
    
    push    IDC_ARROW
    push    0
    call    [LoadCursor]
    mov     [wc_hCursor], eax
    
    mov     [wc_hbrBackground], COLOR_WINDOW + 1
    mov     [wc_lpszClassName], ClassName
    
    push    wc_cbSize
    call    [RegisterClassEx]
    
    ; Preparar rect local
    mov     dword [ebp-16], 0
    mov     dword [ebp-12], 0
    mov     dword [ebp-8], WINDOW_WIDTH
    mov     dword [ebp-4], WINDOW_HEIGHT
    
    push    FALSE
    push    WS_OVERLAPPEDWINDOW
    lea     eax, [ebp-16]
    push    eax
    call    [AdjustWindowRect]
    
    mov     ecx, [ebp-8]
    sub     ecx, [ebp-16]
    mov     edx, [ebp-4]
    sub     edx, [ebp-12]
    
    ; CreateWindowEx
    push    0
    push    dword [hInstance]
    push    0
    push    0
    push    edx
    push    ecx
    push    CW_USEDEFAULT
    push    CW_USEDEFAULT
    push    WS_OVERLAPPEDWINDOW and not (WS_MAXIMIZEBOX or WS_THICKFRAME)
    push    WindowName
    push    ClassName
    push    0
    call    [CreateWindowEx]
    mov     [hWnd], eax
    
    push    SW_SHOWNORMAL
    push    dword [hWnd]
    call    [ShowWindow]
    
    push    dword [hWnd]
    call    [UpdateWindow]
    
.loop:
    push    0
    push    0
    push    0
    push    msg_hwnd
    call    [GetMessage]
    test    eax, eax
    jz      .end
    
    push    msg_hwnd
    call    [TranslateMessage]
    
    push    msg_hwnd
    call    [DispatchMessage]
    jmp     .loop
    
.end:
    mov     eax, [msg_wParam]
    leave
    ret

; ============================================================================
; WNDPROC
; ============================================================================
WndProc:
    push    ebp
    mov     ebp, esp
    
    mov     eax, [ebp+12]
    
    cmp     eax, WM_CREATE
    je      .wm_create
    cmp     eax, WM_TIMER
    je      .wm_timer
    cmp     eax, WM_KEYDOWN
    je      .wm_keydown
    cmp     eax, WM_PAINT
    je      .wm_paint
    cmp     eax, WM_DESTROY
    je      .wm_destroy
    
    push    dword [ebp+20]
    push    dword [ebp+16]
    push    dword [ebp+12]
    push    dword [ebp+8]
    call    [DefWindowProc]
    pop     ebp
    ret     16
    
.wm_create:
    push    0
    push    TIMER_INTERVAL
    push    TIMER_ID
    push    dword [ebp+8]
    call    [SetTimer]
    xor     eax, eax
    pop     ebp
    ret     16
    
.wm_timer:
    cmp     [gameOver], 0
    jne     .skip
    call    UpdateGame
.skip:
    push    FALSE
    push    0
    push    dword [ebp+8]
    call    [InvalidateRect]
    xor     eax, eax
    pop     ebp
    ret     16
    
.wm_keydown:
    mov     eax, [ebp+16]
    
    cmp     eax, VK_ESCAPE
    je      .esc
    
    cmp     [gameOver], 0
    jne     .check_r
    
    cmp     eax, VK_LEFT
    je      .left
    cmp     eax, VK_RIGHT
    je      .right
    jmp     .done
    
.check_r:
    cmp     eax, 'R'
    je      .restart
    jmp     .done
    
.esc:
    push    0
    call    [PostQuitMessage]
    jmp     .done
    
.left:
    mov     eax, [playerX]
    sub     eax, PLAYER_SPEED
    cmp     eax, 0
    jl      .done
    mov     [playerX], eax
    jmp     .done
    
.right:
    mov     eax, [playerX]
    add     eax, PLAYER_SPEED
    cmp     eax, WINDOW_WIDTH - PLAYER_SIZE
    jg      .done
    mov     [playerX], eax
    jmp     .done
    
.restart:
    call    ResetGame
    
.done:
    xor     eax, eax
    pop     ebp
    ret     16
    
.wm_paint:
    push    ps_hdc
    push    dword [ebp+8]
    call    [BeginPaint]
    mov     [hdc], eax
    
    call    DrawGame
    
    push    ps_hdc
    push    dword [ebp+8]
    call    [EndPaint]
    xor     eax, eax
    pop     ebp
    ret     16
    
.wm_destroy:
    push    TIMER_ID
    push    dword [ebp+8]
    call    [KillTimer]
    push    0
    call    [PostQuitMessage]
    xor     eax, eax
    pop     ebp
    ret     16

; ============================================================================
; UPDATE GAME
; ============================================================================
UpdateGame:
    mov     eax, [obstacleY]
    add     eax, OBSTACLE_SPEED
    mov     [obstacleY], eax
    
    cmp     eax, WINDOW_HEIGHT
    jle     .no_reset
    
    mov     [obstacleY], 0
    
    call    [GetTickCount]
    xor     edx, edx
    mov     ecx, WINDOW_WIDTH - OBSTACLE_WIDTH
    div     ecx
    mov     [obstacleX], edx
    
    inc     [score]
    
.no_reset:
    call    CheckCollision
    ret

; ============================================================================
; CHECK COLLISION
; ============================================================================
CheckCollision:
    mov     eax, [playerX]
    add     eax, PLAYER_SIZE
    cmp     eax, [obstacleX]
    jle     .no
    
    mov     eax, [obstacleX]
    add     eax, OBSTACLE_WIDTH
    cmp     eax, [playerX]
    jle     .no
    
    mov     eax, [playerY]
    add     eax, PLAYER_SIZE
    cmp     eax, [obstacleY]
    jle     .no
    
    mov     eax, [obstacleY]
    add     eax, OBSTACLE_HEIGHT
    cmp     eax, [playerY]
    jle     .no
    
    mov     [gameOver], 1
.no:
    ret

; ============================================================================
; RESET GAME
; ============================================================================
ResetGame:
    mov     [playerX], WINDOW_WIDTH / 2
    mov     [playerY], WINDOW_HEIGHT - 80
    mov     [obstacleX], WINDOW_WIDTH / 2
    mov     [obstacleY], 0
    mov     [score], 0
    mov     [gameOver], 0
    ret

; ============================================================================
; DRAW GAME
; ============================================================================
DrawGame:
    push    ebp
    mov     ebp, esp
    sub     esp, 80
    push    ebx
    push    esi
    push    edi
    
    ; CreateCompatibleDC
    push    dword [hdc]
    call    [CreateCompatibleDC]
    mov     [hdcMem], eax
    
    ; CreateCompatibleBitmap
    push    WINDOW_HEIGHT
    push    WINDOW_WIDTH
    push    dword [hdc]
    call    [CreateCompatibleBitmap]
    mov     [hBitmap], eax
    
    push    eax
    push    dword [hdcMem]
    call    [SelectObject]
    mov     [hOldBitmap], eax
    
    ; Fundo azul
    push    0x00B8D0FF
    call    [CreateSolidBrush]
    mov     ebx, eax
    
    mov     [rect_left], 0
    mov     [rect_top], 0
    mov     [rect_right], WINDOW_WIDTH
    mov     [rect_bottom], WINDOW_HEIGHT
    
    push    ebx
    push    rect_left
    push    dword [hdcMem]
    call    [FillRect]
    
    push    ebx
    call    [DeleteObject]
    
    ; Jogador (verde)
    push    0x0000FF00
    call    [CreateSolidBrush]
    push    eax
    push    dword [hdcMem]
    call    [SelectObject]
    
    mov     eax, [playerX]
    mov     ebx, [playerY]
    add     eax, PLAYER_SIZE
    add     ebx, PLAYER_SIZE
    
    push    ebx
    push    eax
    sub     eax, PLAYER_SIZE
    sub     ebx, PLAYER_SIZE
    push    ebx
    push    eax
    push    dword [hdcMem]
    call    [Rectangle]
    
    call    [DeleteObject]
    
    ; Obstáculo (vermelho)
    push    0x000000FF
    call    [CreateSolidBrush]
    push    eax
    push    dword [hdcMem]
    call    [SelectObject]
    
    mov     eax, [obstacleX]
    mov     ebx, [obstacleY]
    add     eax, OBSTACLE_WIDTH
    add     ebx, OBSTACLE_HEIGHT
    
    push    ebx
    push    eax
    sub     eax, OBSTACLE_WIDTH
    sub     ebx, OBSTACLE_HEIGHT
    push    ebx
    push    eax
    push    dword [hdcMem]
    call    [Rectangle]
    
    call    [DeleteObject]
    
    ; Fonte
    push    0
    push    FF_DONTCARE or DEFAULT_PITCH
    push    DEFAULT_QUALITY
    push    CLIP_DEFAULT_PRECIS
    push    OUT_DEFAULT_PRECIS
    push    DEFAULT_CHARSET
    push    FALSE
    push    FALSE
    push    FW_BOLD
    push    0
    push    0
    push    0
    push    24
    call    [CreateFont]
    push    eax
    push    dword [hdcMem]
    call    [SelectObject]
    mov     esi, eax
    
    push    TRANSPARENT
    push    dword [hdcMem]
    call    [SetBkMode]
    
    push    0x00000000
    push    dword [hdcMem]
    call    [SetTextColor]
    
    ; Preparar texto
    lea     edi, [ebp-80]
    mov     esi, scoreText
.copy:
    lodsb
    test    al, al
    jz      .copied
    stosb
    jmp     .copy
.copied:
    
    mov     eax, [score]
    call    IntToStr
    
    lea     eax, [ebp-80]
    push    eax
    call    [lstrlen]
    
    push    eax
    lea     eax, [ebp-80]
    push    eax
    push    10
    push    10
    push    dword [hdcMem]
    call    [TextOut]
    
    ; Game Over
    cmp     [gameOver], 0
    je      .no_go
    
    push    0x000000FF
    push    dword [hdcMem]
    call    [SetTextColor]
    
    push    gameOverText
    call    [lstrlen]
    
    push    eax
    push    gameOverText
    push    WINDOW_HEIGHT / 2
    push    80
    push    dword [hdcMem]
    call    [TextOut]
    
.no_go:
    push    esi
    push    dword [hdcMem]
    call    [SelectObject]
    call    [DeleteObject]
    
    ; BitBlt
    push    SRCCOPY
    push    0
    push    0
    push    dword [hdcMem]
    push    WINDOW_HEIGHT
    push    WINDOW_WIDTH
    push    0
    push    0
    push    dword [hdc]
    call    [BitBlt]
    
    push    dword [hOldBitmap]
    push    dword [hdcMem]
    call    [SelectObject]
    
    push    dword [hBitmap]
    call    [DeleteObject]
    
    push    dword [hdcMem]
    call    [DeleteDC]
    
    pop     edi
    pop     esi
    pop     ebx
    leave
    ret

; ============================================================================
; INT TO STRING
; ============================================================================
IntToStr:
    push    ebx
    push    ecx
    push    edx
    push    esi
    
    test    eax, eax
    jnz     .not_zero
    mov     byte [edi], '0'
    inc     edi
    mov     byte [edi], 0
    jmp     .done
    
.not_zero:
    mov     ebx, eax
    mov     esi, edi
    mov     ecx, 10
    
.count:
    xor     edx, edx
    div     ecx
    inc     edi
    test    eax, eax
    jnz     .count
    
    mov     byte [edi], 0
    dec     edi
    mov     eax, ebx
    mov     ecx, 10
    
.convert:
    xor     edx, edx
    div     ecx
    add     dl, '0'
    mov     [edi], dl
    dec     edi
    test    eax, eax
    jnz     .convert
    
.done:
    pop     esi
    pop     edx
    pop     ecx
    pop     ebx
    ret

; ============================================================================
; IMPORTS - Definição manual da tabela de imports
; ============================================================================
section '.idata' import data readable writeable

dd 0,0,0,RVA kernel32_name,RVA kernel32_table
dd 0,0,0,RVA user32_name,RVA user32_table
dd 0,0,0,RVA gdi32_name,RVA gdi32_table
dd 0,0,0,0,0

kernel32_table:
GetModuleHandle dd RVA _GetModuleHandle
ExitProcess     dd RVA _ExitProcess
GetTickCount    dd RVA _GetTickCount
lstrlen         dd RVA _lstrlen
                dd 0

user32_table:
RegisterClassEx   dd RVA _RegisterClassEx
CreateWindowEx    dd RVA _CreateWindowEx
ShowWindow        dd RVA _ShowWindow
UpdateWindow      dd RVA _UpdateWindow
GetMessage        dd RVA _GetMessage
TranslateMessage  dd RVA _TranslateMessage
DispatchMessage   dd RVA _DispatchMessage
DefWindowProc     dd RVA _DefWindowProc
PostQuitMessage   dd RVA _PostQuitMessage
BeginPaint        dd RVA _BeginPaint
EndPaint          dd RVA _EndPaint
InvalidateRect    dd RVA _InvalidateRect
SetTimer          dd RVA _SetTimer
KillTimer         dd RVA _KillTimer
LoadIcon          dd RVA _LoadIcon
LoadCursor        dd RVA _LoadCursor
AdjustWindowRect  dd RVA _AdjustWindowRect
FillRect          dd RVA _FillRect
                  dd 0

gdi32_table:
CreateCompatibleDC     dd RVA _CreateCompatibleDC
CreateCompatibleBitmap dd RVA _CreateCompatibleBitmap
SelectObject           dd RVA _SelectObject
DeleteObject           dd RVA _DeleteObject
DeleteDC               dd RVA _DeleteDC
BitBlt                 dd RVA _BitBlt
Rectangle              dd RVA _Rectangle
CreateSolidBrush       dd RVA _CreateSolidBrush
CreateFont             dd RVA _CreateFont
SetBkMode              dd RVA _SetBkMode
SetTextColor           dd RVA _SetTextColor
TextOut                dd RVA _TextOut
                       dd 0

kernel32_name db 'KERNEL32.DLL',0
user32_name   db 'USER32.DLL',0
gdi32_name    db 'GDI32.DLL',0

_GetModuleHandle      dw 0
                      db 'GetModuleHandleA',0
_ExitProcess          dw 0
                      db 'ExitProcess',0
_GetTickCount         dw 0
                      db 'GetTickCount',0
_lstrlen              dw 0
                      db 'lstrlenA',0

_RegisterClassEx      dw 0
                      db 'RegisterClassExA',0
_CreateWindowEx       dw 0
                      db 'CreateWindowExA',0
_ShowWindow           dw 0
                      db 'ShowWindow',0
_UpdateWindow         dw 0
                      db 'UpdateWindow',0
_GetMessage           dw 0
                      db 'GetMessageA',0
_TranslateMessage     dw 0
                      db 'TranslateMessage',0
_DispatchMessage      dw 0
                      db 'DispatchMessageA',0
_DefWindowProc        dw 0
                      db 'DefWindowProcA',0
_PostQuitMessage      dw 0
                      db 'PostQuitMessage',0
_BeginPaint           dw 0
                      db 'BeginPaint',0
_EndPaint             dw 0
                      db 'EndPaint',0
_InvalidateRect       dw 0
                      db 'InvalidateRect',0
_SetTimer             dw 0
                      db 'SetTimer',0
_KillTimer            dw 0
                      db 'KillTimer',0
_LoadIcon             dw 0
                      db 'LoadIconA',0
_LoadCursor           dw 0
                      db 'LoadCursorA',0
_AdjustWindowRect     dw 0
                      db 'AdjustWindowRect',0
_FillRect             dw 0
                      db 'FillRect',0

_CreateCompatibleDC   dw 0
                      db 'CreateCompatibleDC',0
_CreateCompatibleBitmap dw 0
                        db 'CreateCompatibleBitmap',0
_SelectObject         dw 0
                      db 'SelectObject',0
_DeleteObject         dw 0
                      db 'DeleteObject',0
_DeleteDC             dw 0
                      db 'DeleteDC',0
_BitBlt               dw 0
                      db 'BitBlt',0
_Rectangle            dw 0
                      db 'Rectangle',0
_CreateSolidBrush     dw 0
                      db 'CreateSolidBrush',0
_CreateFont           dw 0
                      db 'CreateFontA',0
_SetBkMode            dw 0
                      db 'SetBkMode',0
_SetTextColor         dw 0
                      db 'SetTextColor',0
_TextOut              dw 0
                      db 'TextOutA',0