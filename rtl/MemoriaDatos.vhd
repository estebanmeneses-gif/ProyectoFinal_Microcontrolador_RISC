LIBRARY ieee;                                        
USE ieee.std_logic_1164.ALL;                         
USE ieee.numeric_std.ALL;                            
USE work.pkg_mcu.ALL;                                

ENTITY MemoriaDatos IS                               -- Entradas y salidas de la memoria
    PORT (
        clk      : IN STD_LOGIC;                     -- Reloj del sistema
        ce       : IN STD_LOGIC;                     -- Habilitación de reloj
        ram_we   : IN STD_LOGIC;                     -- Escritura 
        address  : IN STD_LOGIC_VECTOR(3 DOWNTO 0);  -- Dirección de palabra
        data_in  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato a escribir
        data_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Dato leído
    );
END MemoriaDatos;

ARCHITECTURE behave OF MemoriaDatos IS               -- Cómo funciona la memoria
    SIGNAL RAM_CONTENT : ram_array_t := (OTHERS => (OTHERS => '0'));  -- RAM de 16x8, inicia en ceros
    SIGNAL addr_int    : INTEGER RANGE 0 TO RAM_DEPTH - 1;            -- Dirección como número (0 a 15)
BEGIN
    addr_int <= TO_INTEGER(UNSIGNED(address));       -- Pasa la dirección de binario a entero

    PROCESS (clk)                                    -- Proceso que depende del reloj
    BEGIN
        IF rising_edge(clk) THEN                     -- En el flanco de subida
            IF ce = '1' AND ram_we = '1' THEN        -- Si está habilitado y se pide escribir
                RAM_CONTENT(addr_int) <= data_in;    -- Guarda el dato en esa dirección
            END IF;
        END IF;
    END PROCESS;

    data_out <= RAM_CONTENT(addr_int);               -- Lectura directa, sin esperar el reloj
END behave;