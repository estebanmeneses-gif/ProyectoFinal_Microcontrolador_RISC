LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY top_system IS
    GENERIC (
        DIVISOR_LENTO    : INTEGER := 12_500_000; -- 4 pasos/s
        LDR_ACTIVO_ALTO  : BOOLEAN := TRUE;       -- DO del módulo LDR 
        TEMP_ACTIVO_ALTO : BOOLEAN := TRUE        -- DO del módulo de temperatura 
    );
    PORT (
        clk      : IN STD_LOGIC;                      -- CLOCK_50 
        rst_n    : IN STD_LOGIC;                      -- BUTTON0  
        SW       : IN STD_LOGIC_VECTOR(9 DOWNTO 0);   -- Switches
        ldr_in   : IN STD_LOGIC;                      -- sensor de luz
        temp_in  : IN STD_LOGIC;                      -- sensor de temperatura
        luz_out  : OUT STD_LOGIC;                     -- actuador de iluminación
        vent_out : OUT STD_LOGIC;                     -- actuador de ventilación
        LEDG     : OUT STD_LOGIC_VECTOR(9 DOWNTO 0);  -- LEDs verdes
        HEX0_D   : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);  -- Display 0
        HEX1_D   : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);  -- Display 1
        HEX2_D   : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);  -- Display 2
        HEX3_D   : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);  -- Display 3
        HEX0_DP, HEX1_DP, HEX2_DP, HEX3_DP : OUT STD_LOGIC  -- Puntos decimales de los displays
    );
END top_system;

ARCHITECTURE structural OF top_system IS
    SIGNAL rst_n_int : STD_LOGIC;                                          -- Reset ya sincronizado
    SIGNAL ce        : STD_LOGIC;                                          -- Habilita cada paso del micro
    SIGNAL mem_addr, mem_wdata, mem_rdata : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- dirección, dato a escribir y dato leído
    SIGNAL mem_we, ram_we, out_we         : STD_LOGIC;                     -- Señales de escritura
    SIGNAL ram_rdata, in_port, out_port   : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato de RAM y puertos
    SIGNAL dbg_pc, dbg_ir                 : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- PC e instrucción para ver en displays
    SIGNAL dbg_state                      : STD_LOGIC_VECTOR(2 DOWNTO 0);  -- Estado actual de la FSM
    SIGNAL ldr_act, temp_act              : STD_LOGIC;                     -- Sensores ya corregidos
    SIGNAL oscuro, calor                  : STD_LOGIC;                     -- Lo que realmente le llega al micro
    SIGNAL latido                         : STD_LOGIC := '0';              -- Parpadeo para ver que el micro corre
BEGIN
    -- Reset sincronizado
    u_rst : ENTITY work.reset_sync
        PORT MAP (clk => clk, rst_n_in => rst_n, rst_n_out => rst_n_int);  -- El botón entra y sale sincronizado con el reloj

    -- Habilitación de reloj 
    u_ce : ENTITY work.GeneradorEnable
        GENERIC MAP (DIVISOR => DIVISOR_LENTO)                                -- Cuánto se divide en modo lento
        PORT MAP (clk => clk, rst_n => rst_n_int, lento => SW(8), ce => ce);  -- Genera ce rápido o lento según SW8

    -- Polaridad de los sensores y selección de fuente 
    ldr_act  <= ldr_in  WHEN LDR_ACTIVO_ALTO  ELSE NOT ldr_in;   -- Invierte el LDR si trabaja al revés
    temp_act <= temp_in WHEN TEMP_ACTIVO_ALTO ELSE NOT temp_in;  -- Invierte el de temperatura si trabaja al revés
    oscuro   <= SW(2) WHEN SW(4) = '1' ELSE ldr_act;             -- SW4 en 1: se simula con SW2, en 0: sensor real
    calor    <= SW(3) WHEN SW(4) = '1' ELSE temp_act;            -- SW4 en 1: se simula con SW3, en 0: sensor real

    -- Núcleo del microcontrolador
    u_mcu : ENTITY work.Microcontrolador
        PORT MAP (
            clk => clk, rst_n => rst_n_int, ce => ce,                 -- Reloj, reset y habilitación
            mem_addr => mem_addr, mem_wdata => mem_wdata,             -- Dirección y dato que manda la CPU
            mem_we => mem_we, mem_rdata => mem_rdata,                 -- Escritura y dato que recibe la CPU
            dbg_pc => dbg_pc, dbg_ir => dbg_ir, dbg_state => dbg_state);  -- Salidas para ver lo que pasa adentro

    -- Decodificador del mapa de memoria
    u_map : ENTITY work.MapaMemoria
        PORT MAP (
            addr => mem_addr, we => mem_we, ram_rdata => ram_rdata,  -- Recibe la dirección y el dato de la RAM
            in_port => in_port, out_port => out_port,                -- Recibe los datos de los puertos
            ram_we => ram_we, out_we => out_we, rdata => mem_rdata); -- Decide dónde escribir y qué devolver

    -- Memoria de datos
    u_ram : ENTITY work.MemoriaDatos
        PORT MAP (
            clk => clk, ce => ce, ram_we => ram_we,                -- Reloj, habilitación y escritura
            address => mem_addr(3 DOWNTO 0), data_in => mem_wdata, -- Solo usa 4 bits: 16 posiciones
            data_out => ram_rdata);                                -- Dato leído de la RAM

    -- Puertos de entrada/salida
    u_io : ENTITY work.PuertosES
        PORT MAP (
            clk => clk, rst_n => rst_n_int, ce => ce,                  -- Reloj, reset y habilitación
            sw_luz => SW(0), sw_vent => SW(1), sw_modo => SW(9),       -- SW0 luz, SW1 ventilación, SW9 modo
            oscuro => oscuro, calor => calor,                          -- Señales de los sensores
            out_we => out_we, data_in => mem_wdata,                    -- Escritura en el puerto de salida
            in_port => in_port, out_port => out_port);                 -- Puertos que se conectan al bus

    -- Displays de 7 segmentos (SW7 elige la vista)
    u_disp : ENTITY work.Pantallas
        PORT MAP (
            sel_vista => SW(7), pc => dbg_pc, ir => dbg_ir,  -- SW7 escoge entre PC/IR o puertos
            in_port => in_port, out_port => out_port,        -- Datos de los puertos
            HEX0_D => HEX0_D, HEX1_D => HEX1_D,              -- Displays de la derecha
            HEX2_D => HEX2_D, HEX3_D => HEX3_D);             -- Displays de la izquierda

    -- Latido: cambia en cada FETCH, visible en modo lento
    PROCESS (clk, rst_n_int)
    BEGIN
        IF rst_n_int = '0' THEN                          -- Con reset el latido arranca apagado
            latido <= '0';
        ELSIF rising_edge(clk) THEN                      -- En cada flanco de subida del reloj
            IF ce = '1' AND dbg_state = "000" THEN       -- Si hay paso y está en FETCH
                latido <= NOT latido;                    -- Cambia de estado (prende/apaga)
            END IF;
        END IF;
    END PROCESS;

    -- Actuadores físicos
    luz_out  <= out_port(OUT_LUZ);   -- Saca al GPIO el bit de la luz
    vent_out <= out_port(OUT_VENT);  -- Saca al GPIO el bit de la ventilación

    -- LEDs indicadores
    LEDG(0)          <= out_port(OUT_LUZ);   -- Iluminación encendida
    LEDG(1)          <= out_port(OUT_VENT);  -- Ventilación encendida
    LEDG(2)          <= in_port(IN_OSCURO);  -- Sensor: oscuro
    LEDG(3)          <= in_port(IN_CALOR);   -- Sensor: calor
    LEDG(6 DOWNTO 4) <= dbg_state;           -- Estado de la FSM
    LEDG(7)          <= '0';                 -- Sin uso
    LEDG(8)          <= latido;              -- Latido de la CPU
    LEDG(9)          <= out_port(OUT_AUTO);  -- Modo automático activo

    HEX0_DP <= '1';  -- Punto decimal apagado
    HEX1_DP <= '1';  -- Punto decimal apagado
    HEX2_DP <= '1';  -- Punto decimal apagado
    HEX3_DP <= '1';  -- Punto decimal apagado
END structural;