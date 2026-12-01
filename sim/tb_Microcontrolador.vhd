-- ============================================================================
-- TESTBENCH: tb_Microcontrolador.vhd
-- DESCRIPCIÓN: Verifica el núcleo ejecutando el programa real de la ROM.
--              El testbench implementa su PROPIO modelo de bus de datos
--              (RAM 16x8 + puertos 0xF0/0xF1) para comprobar, de forma
--              independiente del RTL de memoria, que el programa:
--                C1. Arranca en PC = 0 tras el reset.
--                C2. Guarda la copia de las entradas en RAM[0].
--                C3. Guarda la última salida en RAM[1].
--                C4. Incrementa el contador de iteraciones en RAM[2].
--                C5. Calcula la salida correcta para las 32 combinaciones
--                    de modo, switches y sensores.
--              Además mide la duración (en ciclos) de una iteración.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE work.pkg_mcu.ALL;

ENTITY tb_Microcontrolador IS
END tb_Microcontrolador;

ARCHITECTURE sim OF tb_Microcontrolador IS
    CONSTANT T_CLK : TIME := 20 ns;
    SIGNAL clk      : STD_LOGIC := '0';
    SIGNAL rst_n    : STD_LOGIC := '0';
    SIGNAL fin      : BOOLEAN := FALSE;
    SIGNAL addr, wdata, rdata : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL we       : STD_LOGIC;
    SIGNAL pc, ir   : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL st       : STD_LOGIC_VECTOR(2 DOWNTO 0);
    -- Modelo de referencia del bus de datos
    SIGNAL ram      : ram_array_t := (OTHERS => (OTHERS => '0'));
    SIGNAL in_port  : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"00";
    SIGNAL out_port : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"00";
    SIGNAL n_out_wr : INTEGER := 0;   -- Escrituras al puerto de salida

    FUNCTION salida_esperada(e : STD_LOGIC_VECTOR(7 DOWNTO 0)) RETURN STD_LOGIC_VECTOR IS
        VARIABLE s : STD_LOGIC_VECTOR(7 DOWNTO 0) := x"00";
    BEGIN
        IF e(IN_MODO) = '0' THEN            -- Manual: actuadores = switches
            s(OUT_LUZ)  := e(IN_SW_LUZ);
            s(OUT_VENT) := e(IN_SW_VENT);
        ELSE                                 -- Automático: actuadores = sensores
            s(OUT_AUTO) := '1';
            s(OUT_LUZ)  := e(IN_OSCURO);
            s(OUT_VENT) := e(IN_CALOR);
        END IF;
        RETURN s;
    END FUNCTION;

    FUNCTION hex(v : STD_LOGIC_VECTOR(7 DOWNTO 0)) RETURN STRING IS
        CONSTANT d : STRING(1 TO 16) := "0123456789ABCDEF";
    BEGIN
        RETURN d(TO_INTEGER(UNSIGNED(v(7 DOWNTO 4))) + 1) & d(TO_INTEGER(UNSIGNED(v(3 DOWNTO 0))) + 1);
    END FUNCTION;
BEGIN
    clk <= NOT clk AFTER T_CLK / 2 WHEN NOT fin ELSE '0';

    DUT : ENTITY work.Microcontrolador
        PORT MAP (
            clk => clk, rst_n => rst_n, ce => '1',
            mem_addr => addr, mem_wdata => wdata, mem_we => we, mem_rdata => rdata,
            dbg_pc => pc, dbg_ir => ir, dbg_state => st);

    -- Modelo del bus: lectura combinacional, escritura síncrona
    rdata <= ram(TO_INTEGER(UNSIGNED(addr(3 DOWNTO 0)))) WHEN addr(7 DOWNTO 4) = "0000" ELSE
             in_port  WHEN addr = ADDR_IN_PORT ELSE
             out_port WHEN addr = ADDR_OUT_PORT ELSE x"00";

    PROCESS (clk)
    BEGIN
        IF rising_edge(clk) AND we = '1' THEN
            IF addr(7 DOWNTO 4) = "0000" THEN
                ram(TO_INTEGER(UNSIGNED(addr(3 DOWNTO 0)))) <= wdata;
            ELSIF addr = ADDR_OUT_PORT THEN
                out_port <= wdata;
                n_out_wr <= n_out_wr + 1;
            END IF;
        END IF;
    END PROCESS;

    PROCESS
        VARIABLE errores, pruebas : INTEGER := 0;
        VARIABLE e, s_esp : STD_LOGIC_VECTOR(7 DOWNTO 0);
        VARIABLE cnt0      : INTEGER;
        VARIABLE u         : UNSIGNED(4 DOWNTO 0);
        VARIABLE t0        : TIME;

        PROCEDURE chequear(cond : BOOLEAN; msg : STRING) IS
        BEGIN
            pruebas := pruebas + 1;
            IF NOT cond THEN
                errores := errores + 1;
                REPORT "FALLA: " & msg SEVERITY ERROR;
            END IF;
        END PROCEDURE;

        -- Espera n escrituras completas al puerto de salida
        PROCEDURE esperar_iteraciones(n : INTEGER) IS
            VARIABLE objetivo : INTEGER;
        BEGIN
            objetivo := n_out_wr + n;
            WHILE n_out_wr < objetivo LOOP
                WAIT UNTIL rising_edge(clk);
            END LOOP;
            WAIT UNTIL rising_edge(clk);
        END PROCEDURE;
    BEGIN
        -- C1: reset
        WAIT FOR 3 * T_CLK;
        chequear(pc = x"00" AND ir = x"00" AND st = "000", "C1 estado tras reset");
        rst_n <= '1';

        -- C5: barrido de las 32 combinaciones (modo, sensores, switches)
        FOR i IN 0 TO 31 LOOP
            u := TO_UNSIGNED(i, 5);
            e := (OTHERS => '0');
            e(IN_SW_LUZ)  := u(0);
            e(IN_SW_VENT) := u(1);
            e(IN_OSCURO)  := u(2);
            e(IN_CALOR)   := u(3);
            e(IN_MODO)    := u(4);
            in_port <= e;
            esperar_iteraciones(2);
            s_esp := salida_esperada(e);
            chequear(out_port = s_esp, "C5 entrada " & hex(e) & " salida " & hex(out_port)
                     & " esperada " & hex(s_esp));
            chequear(ram(0) = e, "C2 RAM[0] = entradas (" & hex(e) & ")");
            chequear(ram(1) = s_esp, "C3 RAM[1] = salida (" & hex(s_esp) & ")");
        END LOOP;

        -- C4: el contador RAM[2] avanza 1 por iteración
        cnt0 := TO_INTEGER(UNSIGNED(ram(2)));
        esperar_iteraciones(5);
        chequear(TO_INTEGER(UNSIGNED(ram(2))) = (cnt0 + 5) MOD 256, "C4 contador RAM[2] +5");

        -- Medición de la duración de una iteración (modo manual y automático)
        in_port <= x"03";
        esperar_iteraciones(2);
        t0 := NOW;
        esperar_iteraciones(1);
        REPORT "Iteracion en modo manual: " & INTEGER'IMAGE((NOW - t0) / T_CLK) & " ciclos" SEVERITY NOTE;
        in_port <= x"8C";
        esperar_iteraciones(2);
        t0 := NOW;
        esperar_iteraciones(1);
        REPORT "Iteracion en modo automatico (luz+vent): " & INTEGER'IMAGE((NOW - t0) / T_CLK) & " ciclos" SEVERITY NOTE;

        IF errores = 0 THEN
            REPORT "tb_Microcontrolador: " & INTEGER'IMAGE(pruebas) & "/" & INTEGER'IMAGE(pruebas)
                & " comprobaciones PASAN" SEVERITY NOTE;
        ELSE
            REPORT "tb_Microcontrolador: " & INTEGER'IMAGE(errores) & " errores de "
                & INTEGER'IMAGE(pruebas) SEVERITY FAILURE;
        END IF;
        fin <= TRUE;
        WAIT;
    END PROCESS;
END sim;
