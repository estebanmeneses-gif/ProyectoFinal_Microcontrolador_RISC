-- ============================================================================
-- MÓDULO: ControlUnit.vhd
-- DESCRIPCIÓN: Máquina de Estados Finitos (FSM tipo Moore, 2 procesos) que
--              implementa el ciclo FETCH -> DECODE -> EXECUTE y genera todas
--              las señales del camino de control.
--
--   S_FETCH      : IR <- ROM[PC], PC <- PC + 1
--   S_DECODE     : Analiza el OpCode y elige el estado de ejecución
--   S_EXEC_ALU   : Ra <- ALU(Ra, Rb), actualiza bandera Z
--   S_EXEC_LDI   : Ra <- ROM[PC] (inmediato), PC <- PC + 1
--   S_EXEC_LOAD  : Ra <- MEM[Rb]  (RAM o puerto de entrada)
--   S_EXEC_STORE : MEM[Rb] <- Ra  (RAM o puerto de salida)
--   S_EXEC_JUMP  : Si se cumple la condición PC <- ROM[PC], si no PC <- PC + 1
--   S_EXEC_NOP   : No hace nada
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY ControlUnit IS
    PORT (
        clk         : IN STD_LOGIC;                     -- Reloj del sistema
        rst_n       : IN STD_LOGIC;                     -- Reset asíncrono (activo bajo)
        ce          : IN STD_LOGIC;                     -- Habilitación de reloj
        opcode      : IN STD_LOGIC_VECTOR(3 DOWNTO 0);  -- Bits [7:4] del IR
        zero_flag   : IN STD_LOGIC;                     -- Bandera Z registrada
        pc_inc      : OUT STD_LOGIC;                    -- Incrementar PC
        pc_load     : OUT STD_LOGIC;                    -- Cargar salto en PC
        ir_load     : OUT STD_LOGIC;                    -- Capturar instrucción en IR
        reg_we      : OUT STD_LOGIC;                    -- Escribir en banco de registros
        mem_we      : OUT STD_LOGIC;                    -- Escribir en memoria de datos / E-S
        flag_we     : OUT STD_LOGIC;                    -- Actualizar bandera Z
        reg_src     : OUT STD_LOGIC_VECTOR(1 DOWNTO 0); -- Fuente de dato del registro
        alu_sel     : OUT STD_LOGIC_VECTOR(3 DOWNTO 0); -- Operación de la ALU
        state_code  : OUT STD_LOGIC_VECTOR(2 DOWNTO 0)  -- Estado actual (depuración)
    );
END ControlUnit;

ARCHITECTURE behave OF ControlUnit IS
    TYPE state_type IS (
        S_FETCH,
        S_DECODE,
        S_EXEC_ALU,
        S_EXEC_LDI,
        S_EXEC_LOAD,
        S_EXEC_STORE,
        S_EXEC_JUMP,
        S_EXEC_NOP
    );
    SIGNAL current_state, next_state : state_type;
BEGIN
    -- ------------------------------------------------------------------------
    -- Proceso 1: registro de estado (síncrono)
    -- ------------------------------------------------------------------------
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            current_state <= S_FETCH;
        ELSIF rising_edge(clk) THEN
            IF ce = '1' THEN
                current_state <= next_state;
            END IF;
        END IF;
    END PROCESS;

    -- ------------------------------------------------------------------------
    -- Proceso 2: lógica combinacional de próximo estado y salidas
    -- ------------------------------------------------------------------------
    PROCESS (current_state, opcode, zero_flag)
    BEGIN
        -- Valores por defecto: evitan la inferencia de latches
        pc_inc     <= '0';
        pc_load    <= '0';
        ir_load    <= '0';
        reg_we     <= '0';
        mem_we     <= '0';
        flag_we    <= '0';
        reg_src    <= SRC_ALU;
        alu_sel    <= ALU_ADD;
        state_code <= "000";
        next_state <= S_FETCH;

        CASE current_state IS
            -- 1. Búsqueda de instrucción
            WHEN S_FETCH =>
                state_code <= "000";
                ir_load    <= '1';
                pc_inc     <= '1';
                next_state <= S_DECODE;

            -- 2. Decodificación
            WHEN S_DECODE =>
                state_code <= "001";
                CASE opcode IS
                    WHEN OP_ADD | OP_SUB | OP_AND | OP_OR | OP_XOR |
                         OP_NOT | OP_INC | OP_DEC | OP_MOV =>
                        next_state <= S_EXEC_ALU;
                    WHEN OP_LDI   => next_state <= S_EXEC_LDI;
                    WHEN OP_LOAD  => next_state <= S_EXEC_LOAD;
                    WHEN OP_STORE => next_state <= S_EXEC_STORE;
                    WHEN OP_JMP | OP_JZ | OP_JNZ =>
                        next_state <= S_EXEC_JUMP;
                    WHEN OTHERS   => next_state <= S_EXEC_NOP;
                END CASE;

            -- 3A. Operación aritmético-lógica
            WHEN S_EXEC_ALU =>
                state_code <= "010";
                reg_we     <= '1';
                flag_we    <= '1';
                reg_src    <= SRC_ALU;
                CASE opcode IS
                    WHEN OP_ADD => alu_sel <= ALU_ADD;
                    WHEN OP_SUB => alu_sel <= ALU_SUB;
                    WHEN OP_AND => alu_sel <= ALU_AND;
                    WHEN OP_OR  => alu_sel <= ALU_OR;
                    WHEN OP_XOR => alu_sel <= ALU_XOR;
                    WHEN OP_NOT => alu_sel <= ALU_NOT;
                    WHEN OP_INC => alu_sel <= ALU_INC;
                    WHEN OP_DEC => alu_sel <= ALU_DEC;
                    WHEN OP_MOV => alu_sel <= ALU_PASB;
                    WHEN OTHERS => alu_sel <= ALU_ADD;
                END CASE;
                next_state <= S_FETCH;

            -- 3B. Carga de inmediato (segunda palabra de la instrucción)
            WHEN S_EXEC_LDI =>
                state_code <= "011";
                reg_we     <= '1';
                reg_src    <= SRC_IMM;
                pc_inc     <= '1';
                next_state <= S_FETCH;

            -- 3C. Lectura de memoria de datos / puerto de entrada
            WHEN S_EXEC_LOAD =>
                state_code <= "100";
                reg_we     <= '1';
                reg_src    <= SRC_MEM;
                next_state <= S_FETCH;

            -- 3D. Escritura en memoria de datos / puerto de salida
            WHEN S_EXEC_STORE =>
                state_code <= "101";
                mem_we     <= '1';
                next_state <= S_FETCH;

            -- 3E. Saltos (incondicional y condicionales a la bandera Z)
            WHEN S_EXEC_JUMP =>
                state_code <= "110";
                IF opcode = OP_JMP OR
                   (opcode = OP_JZ  AND zero_flag = '1') OR
                   (opcode = OP_JNZ AND zero_flag = '0') THEN
                    pc_load <= '1';          -- PC <- dirección (ROM[PC])
                ELSE
                    pc_inc  <= '1';          -- Salta la palabra de dirección
                END IF;
                next_state <= S_FETCH;

            -- 3F. Sin operación
            WHEN S_EXEC_NOP =>
                state_code <= "111";
                next_state <= S_FETCH;
        END CASE;
    END PROCESS;
END behave;
