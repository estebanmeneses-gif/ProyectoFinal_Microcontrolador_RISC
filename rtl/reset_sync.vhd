LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY reset_sync IS
    PORT (
        clk       : IN STD_LOGIC;  -- Reloj del sistema 
        rst_n_in  : IN STD_LOGIC;  -- Pulsador físico activo en bajo
        rst_n_out : OUT STD_LOGIC  -- Reset interno sincronizado activo en bajo
    );
END reset_sync;

-- Sincronizador de reset
ARCHITECTURE behave OF reset_sync IS
    -- Dos flip-flops en cadena
    SIGNAL ff1, ff2 : STD_LOGIC := '0';
BEGIN
    PROCESS (clk, rst_n_in)
    BEGIN
        -- Reset activo en bajo que no espera al reloj
        IF rst_n_in = '0' THEN
            ff1 <= '0';
            ff2 <= '0';
        -- Sin reset el '1' va pasando por los flip-flops en cada flanco
        ELSIF rising_edge(clk) THEN
            ff1 <= '1';
            ff2 <= ff1;
        END IF;
    END PROCESS;

    -- Salida ya sincronizada sube 2 flancos despues de soltar el reset
    rst_n_out <= ff2;
END behave;
