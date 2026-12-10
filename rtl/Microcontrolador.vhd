LIBRARY ieee;                                          
USE ieee.std_logic_1164.ALL;                          
USE work.pkg_mcu.ALL;                                  

ENTITY Microcontrolador IS                             
    PORT (
        clk        : IN STD_LOGIC;                     -- Reloj del sistema
        rst_n      : IN STD_LOGIC;                     -- Reset 
        ce         : IN STD_LOGIC;                     -- Permite que avance con el reloj
        mem_addr   : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dirección a leer o escribir
        mem_wdata  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Dato que se va a guardar
        mem_we     : OUT STD_LOGIC;                    -- 1 = escribir en memoria
        mem_rdata  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato leído de memoria
        dbg_pc     : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Muestra el contador de programa
        dbg_ir     : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Muestra la instrucción actual
        dbg_state  : OUT STD_LOGIC_VECTOR(2 DOWNTO 0)  -- Muestra el estado actual
    );
END Microcontrolador;

ARCHITECTURE structural OF Microcontrolador IS        
    -- Señales de datos
    SIGNAL pc_value   : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dirección actual del programa
    SIGNAL rom_data   : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Lo que sale de la ROM
    SIGNAL ir_value   : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Instrucción guardada
    SIGNAL reg_a      : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Valor del registro A
    SIGNAL reg_b      : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Valor del registro B
    SIGNAL reg_din    : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato que entra a los registros
    SIGNAL alu_result : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Resultado de la ALU
    SIGNAL alu_zero   : STD_LOGIC;                     -- 1 si el resultado es cero
    SIGNAL z_flag     : STD_LOGIC;                     -- Guarda la bandera de cero
    -- Señales de control
    SIGNAL pc_inc, pc_load, ir_load, reg_we, flag_we : STD_LOGIC; -- Órdenes de la unidad de control
    SIGNAL reg_src    : STD_LOGIC_VECTOR(1 DOWNTO 0);  -- Elige qué dato va al registro
    SIGNAL alu_sel    : STD_LOGIC_VECTOR(3 DOWNTO 0);  -- Elige la operación de la ALU
BEGIN
    -- Contador de programa
    u_pc : ENTITY work.ProgramCounter                  -- Lleva la dirección de la instrucción
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => ce,      -- Reloj, reset y habilitación
            pc_inc => pc_inc, pc_load => pc_load,      -- Avanzar o saltar
            data_in => rom_data, pc_out => pc_value);  -- Dirección de salto y dirección actual

    -- Memoria de programa
    u_rom : ENTITY work.MemoriaPrograma                -- Aquí está guardado el programa
        PORT MAP (address => pc_value, data_out => rom_data); -- Entra la dirección y sale la instrucción

    -- Registro de instrucción
    u_ir : ENTITY work.Registro8Bit                    -- Guarda la instrucción mientras se ejecuta
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => ce,      -- Reloj, reset y habilitación
            load_en => ir_load, data_in => rom_data, data_out => ir_value); -- Carga lo que viene de la ROM

    -- Unidad de control
    u_cu : ENTITY work.ControlUnit                     -- Decide qué se hace en cada paso
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => ce,      -- Reloj, reset y habilitación
            opcode => ir_value(7 DOWNTO 4), zero_flag => z_flag, -- Código de operación y bandera de cero
            pc_inc => pc_inc, pc_load => pc_load, ir_load => ir_load, -- Control del PC y la instrucción
            reg_we => reg_we, mem_we => mem_we, flag_we => flag_we, -- Permisos de escritura
            reg_src => reg_src, alu_sel => alu_sel, state_code => dbg_state); -- Selecciones y estado

    -- Banco de registros R0 a R3
    u_regs : ENTITY work.BancoRegistros                -- Los 4 registros
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => ce, reg_we => reg_we, -- reg_we permite escribir
            sel_a => ir_value(3 DOWNTO 2), sel_b => ir_value(1 DOWNTO 0), -- Bits que eligen los registros
            data_in => reg_din, reg_a_out => reg_a, reg_b_out => reg_b); -- Dato que entra y datos que salen

    -- ALU
    u_alu : ENTITY work.ALU                            -- Hace las operaciones
        PORT MAP (
            A => reg_a, B => reg_b, ALU_Sel => alu_sel,  -- Los dos datos y la operación
            Result => alu_result, Zero => alu_zero);   -- Resultado y aviso de cero

    -- Selector del dato que se guarda en el registro
    WITH reg_src SELECT                                -- Según reg_src se elige el dato
        reg_din <= alu_result WHEN SRC_ALU,            -- Resultado de la ALU
                   mem_rdata  WHEN SRC_MEM,            -- Dato de la memoria
                   rom_data   WHEN SRC_IMM,            -- Número escrito en el programa
                   alu_result WHEN OTHERS;             -- Por defecto la ALU

    -- Bandera Z (solo cambia con operaciones de la ALU)
    PROCESS (clk, rst_n)                               -- Se activa con el reloj o el reset
    BEGIN
        IF rst_n = '0' THEN                            -- Si hay reset
            z_flag <= '0';                             -- La bandera vuelve a 0
        ELSIF rising_edge(clk) THEN                    -- En el flanco de subida
            IF ce = '1' AND flag_we = '1' THEN         -- Si se permite actualizar
                z_flag <= alu_zero;                    -- Guarda si el resultado fue cero
            END IF;
        END IF;
    END PROCESS;

    -- Salidas hacia la memoria
    mem_addr  <= reg_b;                                -- El registro B da la dirección
    mem_wdata <= reg_a;                                -- El registro A da el dato

    dbg_pc <= pc_value;                                -- Saca el PC para revisarlo
    dbg_ir <= ir_value;                                -- Saca la instrucción para revisarla
END structural;