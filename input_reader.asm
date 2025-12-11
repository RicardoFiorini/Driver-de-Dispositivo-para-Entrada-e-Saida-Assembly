; input_reader.asm
; Autor: Ricardo Fiorini Cuato
; GitHub: https://github.com/RicardoFiorini
;
; Descrição: Lê e exibe eventos brutos de um dispositivo de entrada do Linux
;            (ex: teclado, mouse) a partir de /dev/input/.
;            Este programa precisa ser executado com privilégios de root (sudo).
;
; Uso: sudo ./input_reader /dev/input/event<N>

section .data
    ; Mensagens de erro e uso
    error_args_msg  db 'Uso: sudo ./input_reader /dev/input/event<N>', 0xA
    error_args_len  equ $ - error_args_msg
    error_open_msg  db 'Erro ao abrir o arquivo do dispositivo. Verifique o caminho e as permissões (use sudo).', 0xA
    error_open_len  equ $ - error_open_msg
    
    ; Labels para os campos da estrutura input_event
    type_label      db 'Type: '
    type_len        equ $ - type_label
    code_label      db ' Code: '
    code_len        equ $ - code_label
    value_label     db ' Value: '
    value_len       equ $ - value_label
    newline         db 0xA

section .bss
    ; A estrutura input_event no Linux (em sistemas 64-bit) tem 24 bytes:
    ; struct timeval {           (16 bytes)
    ;     long tv_sec;           (8 bytes)
    ;     long tv_usec;          (8 bytes)
    ; };
    ; unsigned short type;       (2 bytes)
    ; unsigned short code;       (2 bytes)
    ; signed int value;         (4 bytes)
    event_buffer resb 24

section .text
    global _start

_start:
    ; Verifica o número de argumentos
    pop rax
    cmp rax, 2
    jne show_usage_error

    pop rdi     ; argv[0]
    pop rdi     ; argv[1] (caminho do dispositivo)

    ; --- Abrir o arquivo do dispositivo ---
    mov rax, 2              ; syscall 'open'
    mov rsi, 0              ; Flags: O_RDONLY (somente leitura)
    syscall

    cmp rax, 0
    jl show_open_error
    mov r12, rax            ; Salva o file descriptor em r12

read_loop:
    ; --- Ler um evento do dispositivo ---
    mov rax, 0              ; syscall 'read'
    mov rdi, r12            ; File descriptor
    mov rsi, event_buffer   ; Buffer para armazenar o evento
    mov rdx, 24             ; Tamanho da estrutura input_event
    syscall

    cmp rax, 0              ; Se read retornar <= 0, houve erro ou o dispositivo foi desconectado
    jle exit_program
    
    ; --- Exibir os dados do evento ---
    ; A estrutura foi lida em 'event_buffer'.
    ; event_buffer+16 -> type (2 bytes)
    ; event_buffer+18 -> code (2 bytes)
    ; event_buffer+20 -> value (4 bytes)

    ; Imprime "Type: "
    mov rax, 1
    mov rdi, 1
    mov rsi, type_label
    mov rdx, type_len
    syscall

    ; Converte e imprime o valor de 'type'
    movzx rsi, word [event_buffer + 16] ; Carrega o 'type' (16-bit) em RSI (64-bit)
    call print_number

    ; Imprime " Code: "
    mov rax, 1
    mov rdi, 1
    mov rsi, code_label
    mov rdx, code_len
    syscall

    ; Converte e imprime o valor de 'code'
    movzx rsi, word [event_buffer + 18] ; Carrega o 'code' (16-bit)
    call print_number

    ; Imprime " Value: "
    mov rax, 1
    mov rdi, 1
    mov rsi, value_label
    mov rdx, value_len
    syscall

    ; Converte e imprime o valor de 'value'
    movsxd rsi, dword [event_buffer + 20] ; Carrega o 'value' (32-bit com sinal)
    call print_number

    ; Imprime uma nova linha
    mov rax, 1
    mov rdi, 1
    mov rsi, newline
    mov rdx, 1
    syscall

    jmp read_loop

exit_program:
    mov rax, 3              ; syscall 'close'
    mov rdi, r12            ; file descriptor
    syscall
    
    mov rax, 60
    xor rdi, rdi
    syscall

; --- Procedimento para imprimir um número (RSI) em decimal ---
print_number:
    mov rax, rsi
    mov rdi, rsp
    sub rdi, 16             ; Aloca espaço na pilha para a string
    mov byte [rdi+15], 0xA  ; Nova linha no final
    mov r10, rdi
    add r10, 14
    
    ; Trata números negativos
    test rax, rax
    jns .convert_loop
    neg rax
    push rax
    mov rax, 1
    mov rdi, 1
    mov rsi, 45 ; '-'
    mov rdx, 1
    syscall
    pop rax
    
.convert_loop:
    mov rdx, 0
    mov rbx, 10
    div rbx
    add rdx, '0'
    mov [r10], dl
    dec r10
    test rax, rax
    jnz .convert_loop

    inc r10
    mov rsi, r10
    mov rdx, rdi
    add rdx, 16
    sub rdx, rsi

    mov rax, 1
    mov rdi, 1
    syscall
    ret
    
show_usage_error:
    mov rax, 1
    mov rdi, 2
    mov rsi, error_args_msg
    mov rdx, error_args_len
    syscall
    jmp exit_error

show_open_error:
    mov rax, 1
    mov rdi, 2
    mov rsi, error_open_msg
    mov rdx, error_open_len
    syscall
    
exit_error:
    mov rax, 60
    mov rdi, 1
    syscall