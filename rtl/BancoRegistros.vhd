LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;

ENTITY BancoRegistros IS
    PORT (
        clk       : IN STD_LOGIC;                     -- Reloj
        rst_n     : IN STD_LOGIC;                     -- Reset, se activa en 0
        ce        : IN STD_LOGIC;                     -- Habilitador de reloj
        reg_we    : IN STD_LOGIC;                     -- Permiso para escribir
        sel_a     : IN STD_LOGIC_VECTOR(1 DOWNTO 0);  -- Elige el registro A 
        sel_b     : IN STD_LOGIC_VECTOR(1 DOWNTO 0);  -- Elige el registro B
        data_in   : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato que se va a guardar
        reg_a_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Salida del registro A
        reg_b_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Salida del registro B
    );
END BancoRegistros;

ARCHITECTURE behave OF BancoRegistros IS
    -- Arreglo con los 4 registros de R0 a R3
    TYPE reg_file_type IS ARRAY (0 TO 3) OF STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL regs : reg_file_type;
BEGIN
    -- Proceso de escritura
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN
            regs <= (OTHERS => (OTHERS => '0'));     -- El reset borra todos los registros
        ELSIF rising_edge(clk) THEN
            IF ce = '1' AND reg_we = '1' THEN        -- Solo escribe si ambos están en 1
                regs(TO_INTEGER(UNSIGNED(sel_a))) <= data_in;
            END IF;
        END IF;
    END PROCESS;

    -- La lectura no depende del reloj, las salidas cambian al instante
    reg_a_out <= regs(TO_INTEGER(UNSIGNED(sel_a)));
    reg_b_out <= regs(TO_INTEGER(UNSIGNED(sel_b)));
END behave;