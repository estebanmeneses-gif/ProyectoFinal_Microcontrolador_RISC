LIBRARY ieee;
USE ieee.std_logic_1164.ALL;

ENTITY Registro8Bit IS
    PORT (
        clk      : IN STD_LOGIC;                     -- Reloj
        rst_n    : IN STD_LOGIC;                     -- Reset, se activa con '0'
        ce       : IN STD_LOGIC;                     -- Habilita el registro
        load_en  : IN STD_LOGIC;                     -- Orden de cargar
        data_in  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato que llega de la ROM
        data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Instrucción guardada
    );
END Registro8Bit;

ARCHITECTURE behave OF Registro8Bit IS
    SIGNAL reg_data : STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Aquí se guarda el dato
BEGIN
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN                          -- Reset: todo a cero
            reg_data <= (OTHERS => '0');
        ELSIF rising_edge(clk) THEN                  -- Flanco de subida
            IF ce = '1' AND load_en = '1' THEN       -- Si no, conserva el valor
                reg_data <= data_in;
            END IF;
        END IF;
    END PROCESS;

    data_out <= reg_data;                            -- Muestra lo guardado
END behave;