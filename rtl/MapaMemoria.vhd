-- ============================================================================
-- MÓDULO: MapaMemoria.vhd
-- DESCRIPCIÓN: Decodificador de direcciones del bus de datos.
--   0x00 - 0x0F : RAM de datos       (lectura / escritura)
--   0xF0        : Puerto de entrada  (solo lectura)
--   0xF1        : Puerto de salida   (lectura / escritura)
--   Otras       : lectura 0x00, escritura ignorada
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY MapaMemoria IS
    PORT (
        addr      : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dirección del bus
        we        : IN STD_LOGIC;                     -- Escritura del bus
        ram_rdata : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato leído de la RAM
        in_port   : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Puerto de entrada
        out_port  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Puerto de salida (eco)
        ram_we    : OUT STD_LOGIC;                    -- Escritura en RAM
        out_we    : OUT STD_LOGIC;                    -- Escritura en puerto de salida
        rdata     : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Dato hacia la CPU
    );
END MapaMemoria;

ARCHITECTURE behave OF MapaMemoria IS
    SIGNAL sel_ram, sel_in, sel_out : STD_LOGIC;
BEGIN
    sel_ram <= '1' WHEN addr(7 DOWNTO 4) = "0000" ELSE '0';
    sel_in  <= '1' WHEN addr = ADDR_IN_PORT  ELSE '0';
    sel_out <= '1' WHEN addr = ADDR_OUT_PORT ELSE '0';

    ram_we <= we AND sel_ram;
    out_we <= we AND sel_out;

    rdata <= ram_rdata WHEN sel_ram = '1' ELSE
             in_port   WHEN sel_in  = '1' ELSE
             out_port  WHEN sel_out = '1' ELSE
             (OTHERS => '0');
END behave;
