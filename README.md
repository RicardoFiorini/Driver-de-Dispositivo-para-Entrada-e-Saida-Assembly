# Leitor de Eventos de Dispositivo em Assembly (evdev)

Este projeto é um programa em Assembly para Linux x86-64 que lê e exibe os eventos brutos de um dispositivo de entrada, como um teclado ou mouse. Ele faz isso interagindo com a interface `evdev` do kernel do Linux, que expõe os dispositivos como arquivos em `/dev/input/`.

**Atenção:** Este programa **não é um driver de dispositivo**. Ele é um aplicativo de *user-space* que lê os dados que um driver de dispositivo real (já presente no kernel) fornece. Este projeto é uma demonstração prática da fronteira entre o kernel-space e o user-space.

**Autor:** Ricardo Fiorini Cuato  
**LinkedIn:** [linkedin.com/in/ricardofiorini](https://www.linkedin.com/in/ricardofiorini/)  
**GitHub:** [github.com/RicardoFiorini](https://github.com/RicardoFiorini)

---

## 🏛️ Contexto: User-space vs. Kernel-space

É crucial entender que um programa como este não pode ser um driver de dispositivo real em um sistema operacional moderno.

* **Kernel-space (Anel 0)**: É onde o núcleo do sistema operacional roda. Código aqui tem acesso irrestrito ao hardware, pode gerenciar memória, processos e manipular interrupções de hardware. **Drivers de dispositivo vivem aqui.** Escrever código para o kernel é complexo e requer a criação de Módulos do Kernel (.ko).
* **User-space (Anel 3)**: É onde os aplicativos (navegador, terminal, este programa) rodam. O acesso ao hardware é proibido e protegido pela CPU. Para realizar uma operação privilegiada, um aplicativo deve pedir ao kernel através de uma **chamada de sistema (syscall)**.

Este programa, portanto, opera da maneira correta para uma aplicação: ele pede ao kernel (`open`, `read`) para lhe dar acesso aos dados de baixo nível que o verdadeiro driver já coletou do hardware.

---

## ⚙️ A Interface `evdev`

O kernel do Linux processa as interrupções de hardware de teclados, mouses, etc. Ele então padroniza essa entrada em um formato de "evento" e a disponibiliza em tempo real em arquivos especiais, geralmente em `/dev/input/eventX`.

Cada evento é uma estrutura de 24 bytes (`struct input_event`), contendo:
* **Timestamp**: Quando o evento ocorreu.
* **Type**: O tipo geral do evento (ex: `EV_KEY` para uma tecla, `EV_REL` para movimento relativo do mouse).
* **Code**: O código específico do evento (ex: `KEY_A` para a tecla 'A', `REL_X` para movimento no eixo X).
* **Value**: O valor associado (ex: `1` para tecla pressionada, `0` para solta, ou a quantidade de movimento do mouse).

Nosso programa simplesmente lê essas estruturas de 24 bytes em um loop e imprime os campos `type`, `code` e `value`.

---

## 🛠️ Como Usar

### 1. Encontre o seu Dispositivo

Primeiro, você precisa descobrir qual arquivo em `/dev/input/` corresponde ao seu teclado ou mouse. Execute o comando abaixo:
```bash
cat /proc/bus/input/devices
```
A saída listará todos os seus dispositivos de entrada. Procure por um com o nome do seu teclado ("keyboard") e anote qual `eventX` está na linha que começa com "Handlers=". Por exemplo: `Handlers=sysrq kbd event4`. O dispositivo, neste caso, é `/dev/input/event4`.

### 2. Compile e Execute

Por razões de segurança, o acesso a `/dev/input/` é restrito. **Você deve executar este programa com `sudo`**.

1.  **Salve o código**: `input_reader.asm`.
2.  **Compile e linke**:
    ```bash
    nasm -f elf64 input_reader.asm -o input_reader.o
    ld input_reader.o -o input_reader
    ```
3.  **Execute**:
    Substitua `/dev/input/event4` pelo dispositivo que você encontrou no passo 1.
    ```bash
    sudo ./input_reader /dev/input/event4
    ```

### 3. Interprete a Saída

Agora, com o programa rodando, comece a digitar no teclado. Para cada tecla que você pressionar, você verá (pelo menos) dois eventos:
* Um evento de "tecla pressionada" (`value: 1`).
* Um evento de "sincronização" (`type: 0, code: 0, value: 0`).

Quando você soltar a tecla, verá:
* Um evento de "tecla solta" (`value: 0`).
* Um evento de "sincronização".

Se você segurar uma tecla, verá eventos de "repetição" (`value: 2`). Se estivesse lendo de um mouse, veria eventos com `type` diferente para movimento e cliques.