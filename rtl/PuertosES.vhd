LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY PuertosES IS
    PORT (
        clk       : IN STD_LOGIC;                     -- Reloj del sistema
        rst_n     : IN STD_LOGIC;                     -- Reset, se activa con 0
        ce        : IN STD_LOGIC;                     -- Permite que la CPU escriba en la salida
        sw_luz    : IN STD_LOGIC;                     -- Switch de la luz
        sw_vent   : IN STD_LOGIC;                     -- Switch del ventilador
        sw_modo   : IN STD_LOGIC;                     -- Switch de modo
        oscuro    : IN STD_LOGIC;                     -- Sensor de luz
        calor     : IN STD_LOGIC;                     -- Sensor de temperatura
        out_we    : IN STD_LOGIC;                     -- Orden de escribir en la salida
        data_in   : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato que manda la CPU
        in_port   : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Entradas que lee la CPU
        out_port  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0)  -- Salida hacia los actuadores
    );
END PuertosES;

ARCHITECTURE behave OF PuertosES IS
    SIGNAL raw, sync1, sync2 : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Entradas sin sincronizar, etapa 1 y etapa 2
    SIGNAL out_reg           : STD_LOGIC_VECTOR(7 DOWNTO 0); -- Guarda el valor de la salida
BEGIN
    -- Se juntan las entradas en un solo byte
    raw(IN_SW_LUZ)  <= sw_luz;   -- Bit 0
    raw(IN_SW_VENT) <= sw_vent;  -- Bit 1
    raw(IN_OSCURO)  <= oscuro;   -- Bit 2
    raw(IN_CALOR)   <= calor;    -- Bit 3
    raw(6 DOWNTO 4) <= "000";    -- Bits 4 a 6 sin usar
    raw(IN_MODO)    <= sw_modo;  -- Bit 7

    -- Sincronizador: pasa las entradas por 2 registros para evitar metaestabilidad
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN              -- Si hay reset
            sync1 <= (OTHERS => '0');    -- Limpia la etapa 1
            sync2 <= (OTHERS => '0');    -- Limpia la etapa 2
        ELSIF rising_edge(clk) THEN      -- En cada flanco de subida
            sync1 <= raw;                -- Captura las entradas
            sync2 <= sync1;              -- Pasa lo que tenía la etapa 1
        END IF;
    END PROCESS;

    -- Registro de salida
    PROCESS (clk, rst_n)
    BEGIN
        IF rst_n = '0' THEN                      -- Si hay reset
            out_reg <= (OTHERS => '0');          -- Apaga todo
        ELSIF rising_edge(clk) THEN              -- En cada flanco de subida
            IF ce = '1' AND out_we = '1' THEN    -- Solo si está habilitado y la CPU quiere escribir
                out_reg <= data_in;              -- Guarda el dato de la CPU
            END IF;
        END IF;
    END PROCESS;

    in_port  <= sync2;    -- Entrega las entradas ya sincronizadas
    out_port <= out_reg;  -- Saca el valor guardado
END behave;