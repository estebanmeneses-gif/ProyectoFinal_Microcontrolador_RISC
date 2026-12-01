-- ============================================================================
-- MÓDULO: PuertosES.vhd
-- DESCRIPCIÓN: Puertos de entrada/salida mapeados en memoria.
--   Entrada (0xF0): switches y sensores sincronizados con 2 flip-flops.
--       bit0 = SW0 luz manual      bit1 = SW1 ventilación manual
--       bit2 = oscuro (sensor LDR) bit3 = calor (sensor de temperatura)
--       bit7 = SW9 modo (0 manual / 1 automático)
--   Salida (0xF1): registro escrito por la CPU con STORE.
--       bit0 = iluminación  bit1 = ventilación  bit7 = indicador automático
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY PuertosES IS
    PORT (
        clk       : IN STD_LOGIC;                     -- Reloj del sistema
        rst_n     : IN STD_LOGIC;                     -- Reset (activo bajo)
        ce        : IN STD_LOGIC;                     -- Habilitación de reloj
        -- Entradas físicas (asíncronas)
        sw_luz    : IN STD_LOGIC;
        sw_vent   : IN STD_LOGIC;
        sw_modo   : IN STD_LOGIC;
        oscuro    : IN STD_LOGIC;
        calor     : IN STD_LOGIC;
        -- Interfaz con el bus de datos
        out_we    : IN STD_LOGIC;                     -- Escritura del puerto de salida
        data_in   : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato desde la CPU
        in_port   : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Valor del puerto de entrada
        out_port  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Valor del puerto de salida
    );
END PuertosES;

ARCHITECTURE behave OF PuertosES IS
    SIGNAL raw, sync1, sync2 : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL out_reg           : STD_LOGIC_VECTOR(7 DOWNTO 0);
BEGIN
    -- Agrupación de las entradas físicas en el formato del puerto
    raw(IN_SW_LUZ)  <= sw_luz;
    raw(IN_SW_VENT) <= sw_vent;
    raw(IN_OSCURO)  <= oscuro;
    raw(IN_CALOR)   <= calor;
    raw(6 DOWNTO 4) <= "000";
    raw(IN_MODO)    <= sw_modo;

    -- Sincronizador de 2 etapas (reduce la metaestabilidad)
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            sync1 <= (OTHERS => '0');
            sync2 <= (OTHERS => '0');
        ELSIF rising_edge(clk) THEN
            sync1 <= raw;
            sync2 <= sync1;
        END IF;
    END PROCESS;

    -- Registro del puerto de salida (actuadores apagados tras el reset)
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            out_reg <= (OTHERS => '0');
        ELSIF rising_edge(clk) THEN
            IF ce = '1' AND out_we = '1' THEN
                out_reg <= data_in;
            END IF;
        END IF;
    END PROCESS;

    in_port  <= sync2;
    out_port <= out_reg;
END behave;
