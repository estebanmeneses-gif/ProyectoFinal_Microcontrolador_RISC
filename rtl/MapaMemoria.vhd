LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY MapaMemoria IS
    PORT (
        addr      : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dirección que manda la CPU
        we        : IN STD_LOGIC;                     -- Cuando la CPU quiere escribir
        ram_rdata : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato que sale de la RAM
        in_port   : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato que llega del puerto de entrada
        out_port  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Lo que tiene guardado el puerto de salida
        ram_we    : OUT STD_LOGIC;                    -- Habilita la escritura en la RAM
        out_we    : OUT STD_LOGIC;                    -- Habilita la escritura en el puerto de salida
        rdata     : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Dato que se le devuelve a la CPU
    );
END MapaMemoria;

ARCHITECTURE behave OF MapaMemoria IS
    SIGNAL sel_ram, sel_in, sel_out : STD_LOGIC;  -- Indican qué parte se está usando
BEGIN
    sel_ram <= '1' WHEN addr(7 DOWNTO 4) = "0000" ELSE '0';  -- RAM: direcciones 0x00 a 0x0F
    sel_in  <= '1' WHEN addr = ADDR_IN_PORT  ELSE '0';       -- Se escogió el puerto de entrada
    sel_out <= '1' WHEN addr = ADDR_OUT_PORT ELSE '0';       -- Se escogió el puerto de salida

    ram_we <= we AND sel_ram;  -- Solo escribe en RAM si hay escritura y es su dirección
    out_we <= we AND sel_out;  -- Solo escribe en el puerto si hay escritura y es su dirección

    rdata <= ram_rdata WHEN sel_ram = '1' ELSE  -- Si es RAM, pasa el dato de la RAM
             in_port   WHEN sel_in  = '1' ELSE  -- Si es entrada, pasa lo del puerto de entrada
             out_port  WHEN sel_out = '1' ELSE  -- Si es salida, devuelve lo que tiene el puerto
             (OTHERS => '0');                   -- Si no es ninguno, manda ceros
END behave;