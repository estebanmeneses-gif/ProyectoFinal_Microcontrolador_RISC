LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY ProgramCounter IS
    PORT (
        clk     : IN STD_LOGIC;                     -- Reloj
        rst_n   : IN STD_LOGIC;                     -- Reset, se activa con '0'
        ce      : IN STD_LOGIC;                     -- Solo trabaja si está en '1'
        pc_inc  : IN STD_LOGIC;                     -- Sumar 1
        pc_load : IN STD_LOGIC;                     -- Hacer un salto
        data_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dirección del salto
        pc_out  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Dirección actual
    );
END ProgramCounter;

ARCHITECTURE behave OF ProgramCounter IS
    SIGNAL pc_reg : UNSIGNED(7 DOWNTO 0);            -- Aquí se guarda la dirección
BEGIN
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            pc_reg <= (OTHERS => '0');               -- Vuelve a la dirección 0
        ELSIF rising_edge(clk) THEN                  -- En cada flanco de subida
            IF ce = '1' THEN
                IF pc_load = '1' THEN                -- El salto tiene prioridad
                    pc_reg <= UNSIGNED(data_in);     -- Carga la nueva dirección
                ELSIF pc_inc = '1' THEN
                    pc_reg <= pc_reg + 1;            -- Pasa a la siguiente
                END IF;
            END IF;
        END IF;
    END PROCESS;

    pc_out <= STD_LOGIC_VECTOR(pc_reg);              -- Envía la dirección a la salida
END behave;