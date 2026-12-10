LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY GeneradorEnable IS
    GENERIC (
        DIVISOR : INTEGER := 12_500_000  -- 4 pulsos por segundo
    );
    PORT (
        clk   : IN STD_LOGIC;  -- Reloj de 50 MHz
        rst_n : IN STD_LOGIC;  -- Reset, se activa con '0'
        lento : IN STD_LOGIC;  -- SW8: '1' = modo lento
        ce    : OUT STD_LOGIC  -- Permite que la CPU avance
    );
END GeneradorEnable;

ARCHITECTURE behave OF GeneradorEnable IS
    SIGNAL cnt  : INTEGER RANGE 0 TO DIVISOR - 1 := 0;  -- Contador de ciclos
    SIGNAL tick : STD_LOGIC := '0';                     -- Pulso lento
BEGIN
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN  -- Reset: todo vuelve a cero
            cnt  <= 0;
            tick <= '0';
        ELSIF rising_edge(clk) THEN
            IF cnt = DIVISOR - 1 THEN  -- Llegó al límite: reinicia y da un pulso
                cnt  <= 0;
                tick <= '1';
            ELSE                       -- Si no, sigue contando
                cnt  <= cnt + 1;
                tick <= '0';
            END IF;
        END IF;
    END PROCESS;

    -- Modo lento usa el pulso, modo normal deja ce siempre en '1'
    ce <= tick WHEN lento = '1' ELSE '1';
END behave;