-- ============================================================================
-- MÓDULO: top_system.vhd
-- DESCRIPCIÓN: Nivel superior estructural para la tarjeta DE0 (Cyclone III
--              EP3C16F484C6). Microcontrolador RISC de 8 bits con control de
--              iluminación y ventilación en modo manual y automático.
--
--   Entradas : SW0 luz manual, SW1 ventilación manual, SW9 modo (1 = auto),
--              SW2/SW3 sensores simulados, SW4 fuente de sensores
--              (0 = GPIO, 1 = switches), SW7 vista de displays, SW8 modo lento,
--              GPIO0_D0 sensor de luz (LDR), GPIO0_D1 sensor de temperatura.
--   Salidas  : GPIO0_D2 iluminación, GPIO0_D3 ventilación, LEDG, HEX3..HEX0.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY top_system IS
    GENERIC (
        DIVISOR_LENTO    : INTEGER := 12_500_000; -- Modo lento: 4 pasos/s
        LDR_ACTIVO_ALTO  : BOOLEAN := TRUE;       -- DO del módulo LDR = '1' en oscuridad
        TEMP_ACTIVO_ALTO : BOOLEAN := TRUE        -- DO del módulo de temperatura = '1' con calor
    );
    PORT (
        clk      : IN STD_LOGIC;                      -- CLOCK_50 (PIN_G21)
        rst_n    : IN STD_LOGIC;                      -- BUTTON0  (PIN_H2)
        SW       : IN STD_LOGIC_VECTOR(9 DOWNTO 0);   -- Switches
        ldr_in   : IN STD_LOGIC;                      -- GPIO0_D0: sensor de luz
        temp_in  : IN STD_LOGIC;                      -- GPIO0_D1: sensor de temperatura
        luz_out  : OUT STD_LOGIC;                     -- GPIO0_D2: actuador de iluminación
        vent_out : OUT STD_LOGIC;                     -- GPIO0_D3: actuador de ventilación
        LEDG     : OUT STD_LOGIC_VECTOR(9 DOWNTO 0);  -- LEDs verdes
        HEX0_D   : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX1_D   : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX2_D   : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX3_D   : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX0_DP, HEX1_DP, HEX2_DP, HEX3_DP : OUT STD_LOGIC
    );
END top_system;

ARCHITECTURE structural OF top_system IS
    SIGNAL rst_n_int : STD_LOGIC;
    SIGNAL ce        : STD_LOGIC;
    SIGNAL mem_addr, mem_wdata, mem_rdata : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL mem_we, ram_we, out_we         : STD_LOGIC;
    SIGNAL ram_rdata, in_port, out_port   : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL dbg_pc, dbg_ir                 : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL dbg_state                      : STD_LOGIC_VECTOR(2 DOWNTO 0);
    SIGNAL ldr_act, temp_act              : STD_LOGIC;
    SIGNAL oscuro, calor                  : STD_LOGIC;
    SIGNAL latido                         : STD_LOGIC := '0';
BEGIN
    -- Reset sincronizado
    u_rst : ENTITY work.reset_sync
        PORT MAP (clk => clk, rst_n_in => rst_n, rst_n_out => rst_n_int);

    -- Habilitación de reloj (SW8 = modo lento)
    u_ce : ENTITY work.GeneradorEnable
        GENERIC MAP (DIVISOR => DIVISOR_LENTO)
        PORT MAP (clk => clk, rst_n => rst_n_int, lento => SW(8), ce => ce);

    -- Polaridad de los sensores y selección de fuente (SW4)
    ldr_act  <= ldr_in  WHEN LDR_ACTIVO_ALTO  ELSE NOT ldr_in;
    temp_act <= temp_in WHEN TEMP_ACTIVO_ALTO ELSE NOT temp_in;
    oscuro   <= SW(2) WHEN SW(4) = '1' ELSE ldr_act;
    calor    <= SW(3) WHEN SW(4) = '1' ELSE temp_act;

    -- Núcleo del microcontrolador
    u_mcu : ENTITY work.Microcontrolador
        PORT MAP (
            clk => clk, rst_n => rst_n_int, ce => ce,
            mem_addr => mem_addr, mem_wdata => mem_wdata,
            mem_we => mem_we, mem_rdata => mem_rdata,
            dbg_pc => dbg_pc, dbg_ir => dbg_ir, dbg_state => dbg_state);

    -- Decodificador del mapa de memoria
    u_map : ENTITY work.MapaMemoria
        PORT MAP (
            addr => mem_addr, we => mem_we, ram_rdata => ram_rdata,
            in_port => in_port, out_port => out_port,
            ram_we => ram_we, out_we => out_we, rdata => mem_rdata);

    -- Memoria de datos
    u_ram : ENTITY work.MemoriaDatos
        PORT MAP (
            clk => clk, ce => ce, ram_we => ram_we,
            address => mem_addr(3 DOWNTO 0), data_in => mem_wdata,
            data_out => ram_rdata);

    -- Puertos de entrada/salida
    u_io : ENTITY work.PuertosES
        PORT MAP (
            clk => clk, rst_n => rst_n_int, ce => ce,
            sw_luz => SW(0), sw_vent => SW(1), sw_modo => SW(9),
            oscuro => oscuro, calor => calor,
            out_we => out_we, data_in => mem_wdata,
            in_port => in_port, out_port => out_port);

    -- Displays de 7 segmentos (SW7 elige la vista)
    u_disp : ENTITY work.Pantallas
        PORT MAP (
            sel_vista => SW(7), pc => dbg_pc, ir => dbg_ir,
            in_port => in_port, out_port => out_port,
            HEX0_D => HEX0_D, HEX1_D => HEX1_D,
            HEX2_D => HEX2_D, HEX3_D => HEX3_D);

    -- Latido: cambia en cada FETCH, visible en modo lento
    PROCESS (clk, rst_n_int)
    BEGIN
        IF rst_n_int = '0' THEN
            latido <= '0';
        ELSIF rising_edge(clk) THEN
            IF ce = '1' AND dbg_state = "000" THEN
                latido <= NOT latido;
            END IF;
        END IF;
    END PROCESS;

    -- Actuadores físicos
    luz_out  <= out_port(OUT_LUZ);
    vent_out <= out_port(OUT_VENT);

    -- LEDs indicadores
    LEDG(0)          <= out_port(OUT_LUZ);   -- Iluminación encendida
    LEDG(1)          <= out_port(OUT_VENT);  -- Ventilación encendida
    LEDG(2)          <= in_port(IN_OSCURO);  -- Sensor: oscuro
    LEDG(3)          <= in_port(IN_CALOR);   -- Sensor: calor
    LEDG(6 DOWNTO 4) <= dbg_state;           -- Estado de la FSM
    LEDG(7)          <= '0';
    LEDG(8)          <= latido;              -- Latido de la CPU
    LEDG(9)          <= out_port(OUT_AUTO);  -- Modo automático activo

    HEX0_DP <= '1';
    HEX1_DP <= '1';
    HEX2_DP <= '1';
    HEX3_DP <= '1';
END structural;
