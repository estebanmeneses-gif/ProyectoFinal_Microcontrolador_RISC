-- ============================================================================
-- MÓDULO: Microcontrolador.vhd
-- DESCRIPCIÓN: Núcleo RISC de 8 bits con arquitectura Harvard.
--              Interconecta PC, ROM de programa, IR, unidad de control,
--              banco de registros, ALU y bandera Z. La memoria de datos y los
--              puertos de E/S se acceden por un bus externo (mem_*), con
--              direccionamiento indirecto: dirección = Rb, dato = Ra.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY Microcontrolador IS
    PORT (
        clk        : IN STD_LOGIC;                     -- Reloj del sistema
        rst_n      : IN STD_LOGIC;                     -- Reset (activo bajo)
        ce         : IN STD_LOGIC;                     -- Habilitación de reloj
        -- Bus de memoria de datos (RAM + E/S mapeada en memoria)
        mem_addr   : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección (Rb)
        mem_wdata  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato a escribir (Ra)
        mem_we     : OUT STD_LOGIC;                    -- Escritura (STORE)
        mem_rdata  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato leído (LOAD)
        -- Señales de depuración
        dbg_pc     : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        dbg_ir     : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        dbg_state  : OUT STD_LOGIC_VECTOR(2 DOWNTO 0)
    );
END Microcontrolador;

ARCHITECTURE structural OF Microcontrolador IS
    -- Camino de datos
    SIGNAL pc_value   : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL rom_data   : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL ir_value   : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL reg_a      : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL reg_b      : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL reg_din    : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL alu_result : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL alu_zero   : STD_LOGIC;
    SIGNAL z_flag     : STD_LOGIC;
    -- Camino de control
    SIGNAL pc_inc, pc_load, ir_load, reg_we, flag_we : STD_LOGIC;
    SIGNAL reg_src    : STD_LOGIC_VECTOR(1 DOWNTO 0);
    SIGNAL alu_sel    : STD_LOGIC_VECTOR(3 DOWNTO 0);
BEGIN
    -- Contador de programa: el destino de salto es la segunda palabra (ROM)
    u_pc : ENTITY work.ProgramCounter
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => ce,
            pc_inc => pc_inc, pc_load => pc_load,
            data_in => rom_data, pc_out => pc_value);

    -- Memoria de programa (bus de instrucciones independiente: Harvard)
    u_rom : ENTITY work.MemoriaPrograma
        PORT MAP (address => pc_value, data_out => rom_data);

    -- Registro de instrucción
    u_ir : ENTITY work.Registro8Bit
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => ce,
            load_en => ir_load, data_in => rom_data, data_out => ir_value);

    -- Unidad de control (FSM)
    u_cu : ENTITY work.ControlUnit
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => ce,
            opcode => ir_value(7 DOWNTO 4), zero_flag => z_flag,
            pc_inc => pc_inc, pc_load => pc_load, ir_load => ir_load,
            reg_we => reg_we, mem_we => mem_we, flag_we => flag_we,
            reg_src => reg_src, alu_sel => alu_sel, state_code => dbg_state);

    -- Banco de registros R0..R3
    u_regs : ENTITY work.BancoRegistros
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => ce, reg_we => reg_we,
            sel_a => ir_value(3 DOWNTO 2), sel_b => ir_value(1 DOWNTO 0),
            data_in => reg_din, reg_a_out => reg_a, reg_b_out => reg_b);

    -- ALU
    u_alu : ENTITY work.ALU
        PORT MAP (
            A => reg_a, B => reg_b, ALU_Sel => alu_sel,
            Result => alu_result, Zero => alu_zero);

    -- Multiplexor de escritura del banco de registros
    WITH reg_src SELECT
        reg_din <= alu_result WHEN SRC_ALU,
                   mem_rdata  WHEN SRC_MEM,
                   rom_data   WHEN SRC_IMM,
                   alu_result WHEN OTHERS;

    -- Bandera Z (se actualiza solo en instrucciones de ALU)
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            z_flag <= '0';
        ELSIF rising_edge(clk) THEN
            IF ce = '1' AND flag_we = '1' THEN
                z_flag <= alu_zero;
            END IF;
        END IF;
    END PROCESS;

    -- Bus de datos: direccionamiento indirecto [Rb], dato Ra
    mem_addr  <= reg_b;
    mem_wdata <= reg_a;

    dbg_pc <= pc_value;
    dbg_ir <= ir_value;
END structural;
