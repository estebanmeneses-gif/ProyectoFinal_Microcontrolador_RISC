LIBRARY ieee;                        
USE ieee.std_logic_1164.ALL;         
USE work.pkg_mcu.ALL;                

ENTITY ControlUnit IS                
    PORT (
        clk         : IN STD_LOGIC;                     -- Reloj
        rst_n       : IN STD_LOGIC;                     -- Reset, se activa con 0
        ce          : IN STD_LOGIC;                     -- Permite avanzar de estado
        opcode      : IN STD_LOGIC_VECTOR(3 DOWNTO 0);  -- Código de la instrucción
        zero_flag   : IN STD_LOGIC;                     -- Vale 1 si el resultado fue cero
        pc_inc      : OUT STD_LOGIC;                    -- Suma 1 al PC
        pc_load     : OUT STD_LOGIC;                    -- Carga la dirección de salto
        ir_load     : OUT STD_LOGIC;                    -- Guarda la instrucción en el IR
        reg_we      : OUT STD_LOGIC;                    -- Escribe en los registros
        mem_we      : OUT STD_LOGIC;                    -- Escribe en memoria o puertos
        flag_we     : OUT STD_LOGIC;                    -- Actualiza la bandera Z
        reg_src     : OUT STD_LOGIC_VECTOR(1 DOWNTO 0); -- De dónde viene el dato del registro
        alu_sel     : OUT STD_LOGIC_VECTOR(3 DOWNTO 0); -- Operación que hace la ALU
        state_code  : OUT STD_LOGIC_VECTOR(2 DOWNTO 0)  -- Muestra el estado actual
    );
END ControlUnit;

ARCHITECTURE behave OF ControlUnit IS
    TYPE state_type IS (             -- Estados de la máquina
        S_FETCH,                     -- Buscar instrucción
        S_DECODE,                    -- Decodificar
        S_EXEC_ALU,                  -- Operaciones de la ALU
        S_EXEC_LDI,                  -- Cargar un número directo
        S_EXEC_LOAD,                 -- Leer de memoria
        S_EXEC_STORE,                -- Escribir en memoria
        S_EXEC_JUMP,                 -- Saltos
        S_EXEC_NOP                   -- No hacer nada
    );
    SIGNAL current_state, next_state : state_type;  -- Estado actual y siguiente
BEGIN
    -- Proceso 1: cambia de estado con el reloj
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN                    -- Si hay reset
            current_state <= S_FETCH;          -- vuelve al inicio
        ELSIF rising_edge(clk) THEN            -- En el flanco de subida
            IF ce = '1' THEN                   -- y si está habilitado
                current_state <= next_state;   -- pasa al siguiente estado
            END IF;
        END IF;
    END PROCESS;

    -- Proceso 2: define las salidas y el siguiente estado
    PROCESS (current_state, opcode, zero_flag)
    BEGIN
        -- Valores por defecto para que no se generen latches
        pc_inc     <= '0';           -- PC no avanza
        pc_load    <= '0';           -- No hay salto
        ir_load    <= '0';           -- No carga instrucción
        reg_we     <= '0';           -- No escribe registros
        mem_we     <= '0';           -- No escribe memoria
        flag_we    <= '0';           -- No cambia la bandera Z
        reg_src    <= SRC_ALU;       -- Dato desde la ALU
        alu_sel    <= ALU_ADD;       -- Suma
        state_code <= "000";         -- Código de FETCH
        next_state <= S_FETCH;       -- Siguiente: FETCH

        CASE current_state IS        -- Según el estado actual
            -- 1. Buscar instrucción
            WHEN S_FETCH =>
                state_code <= "000";         -- Estado 0
                ir_load    <= '1';           -- Guarda la instrucción
                pc_inc     <= '1';           -- Apunta a la siguiente palabra
                next_state <= S_DECODE;      -- Va a decodificar

            -- 2. Decodificar
            WHEN S_DECODE =>
                state_code <= "001";         -- Estado 1
                CASE opcode IS               -- Revisa qué instrucción es
                    WHEN OP_ADD | OP_SUB | OP_AND | OP_OR | OP_XOR |   -- Si es aritmética
                         OP_NOT | OP_INC | OP_DEC | OP_MOV =>          -- o lógica
                        next_state <= S_EXEC_ALU;                      -- usa la ALU
                    WHEN OP_LDI   => next_state <= S_EXEC_LDI;         -- Cargar número
                    WHEN OP_LOAD  => next_state <= S_EXEC_LOAD;        -- Leer
                    WHEN OP_STORE => next_state <= S_EXEC_STORE;       -- Escribir
                    WHEN OP_JMP | OP_JZ | OP_JNZ =>                    -- Si es un salto
                        next_state <= S_EXEC_JUMP;                     -- va a saltos
                    WHEN OTHERS   => next_state <= S_EXEC_NOP;         -- NOP
                END CASE;

            -- 3A. Operaciones de la ALU
            WHEN S_EXEC_ALU =>
                state_code <= "010";         -- Estado 2
                reg_we     <= '1';           -- Guarda el resultado
                flag_we    <= '1';           -- Actualiza la bandera Z
                reg_src    <= SRC_ALU;       -- El dato viene de la ALU
                CASE opcode IS               -- Elige la operación
                    WHEN OP_ADD => alu_sel <= ALU_ADD;    -- Suma
                    WHEN OP_SUB => alu_sel <= ALU_SUB;    -- Resta
                    WHEN OP_AND => alu_sel <= ALU_AND;    -- AND
                    WHEN OP_OR  => alu_sel <= ALU_OR;     -- OR
                    WHEN OP_XOR => alu_sel <= ALU_XOR;    -- XOR
                    WHEN OP_NOT => alu_sel <= ALU_NOT;    -- Negación
                    WHEN OP_INC => alu_sel <= ALU_INC;    -- Suma 1
                    WHEN OP_DEC => alu_sel <= ALU_DEC;    -- Resta 1
                    WHEN OP_MOV => alu_sel <= ALU_PASB;   -- Copia B
                    WHEN OTHERS => alu_sel <= ALU_ADD;    -- Por defecto suma
                END CASE;
                next_state <= S_FETCH;       -- Regresa a FETCH

            -- 3B. Cargar un número directo (está en la segunda palabra)
            WHEN S_EXEC_LDI =>
                state_code <= "011";         -- Estado 3
                reg_we     <= '1';           -- Escribe en el registro
                reg_src    <= SRC_IMM;       -- El dato viene de la ROM
                pc_inc     <= '1';           -- Pasa del número a la otra instrucción
                next_state <= S_FETCH;       -- Regresa a FETCH

            -- 3C. Leer de memoria o del puerto de entrada
            WHEN S_EXEC_LOAD =>
                state_code <= "100";         -- Estado 4
                reg_we     <= '1';           -- Escribe en el registro
                reg_src    <= SRC_MEM;       -- El dato viene de memoria
                next_state <= S_FETCH;       -- Regresa a FETCH

            -- 3D. Escribir en memoria o en el puerto de salida
            WHEN S_EXEC_STORE =>
                state_code <= "101";         -- Estado 5
                mem_we     <= '1';           -- Activa la escritura
                next_state <= S_FETCH;       -- Regresa a FETCH

            -- 3E. Saltos
            WHEN S_EXEC_JUMP =>
                state_code <= "110";                          -- Estado 6
                IF opcode = OP_JMP OR                         -- Salta siempre con JMP
                   (opcode = OP_JZ  AND zero_flag = '1') OR   -- con JZ si Z es 1
                   (opcode = OP_JNZ AND zero_flag = '0') THEN -- con JNZ si Z es 0
                    pc_load <= '1';          -- Carga la dirección en el PC
                ELSE
                    pc_inc  <= '1';          -- No salta, pasa de largo la dirección
                END IF;
                next_state <= S_FETCH;       -- Regresa a FETCH

            -- 3F. Sin operación
            WHEN S_EXEC_NOP =>
                state_code <= "111";         -- Estado 7
                next_state <= S_FETCH;       -- Regresa a FETCH
        END CASE;
    END PROCESS;
END behave;