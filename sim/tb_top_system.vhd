-- ============================================================================
-- TESTBENCH: tb_top_system.vhd
-- DESCRIPCIÓN: Verificación del sistema completo tal como se conecta en la
--              DE0: switches, sensores (GPIO), actuadores (GPIO), LEDs y HEX.
--   T1 Reset inicial: actuadores apagados, PC = 00, IR = 00.
--   T2 Modo manual: SW0 y SW1 controlan luz y ventilación; sensores ignorados.
--   T3 Modo automático con sensores en GPIO (SW4 = 0); switches ignorados.
--   T4 Modo automático con sensores simulados por SW2/SW3 (SW4 = 1).
--   T5 Vista de puertos (SW7 = 1) en los displays HEX3..HEX0.
--   T6 Modo lento (SW8 = 1): la CPU avanza solo con los pulsos de ce.
--   T7 Reset en funcionamiento: actuadores a 0 de inmediato.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE work.pkg_mcu.ALL;

ENTITY tb_top_system IS
END tb_top_system;

ARCHITECTURE sim OF tb_top_system IS
    CONSTANT T_CLK : TIME := 20 ns;          -- 50 MHz
    CONSTANT LAT   : INTEGER := 250;         -- Ciclos para que el programa reaccione
    SIGNAL clk      : STD_LOGIC := '0';
    SIGNAL rst_n    : STD_LOGIC := '0';
    SIGNAL fin      : BOOLEAN := FALSE;
    SIGNAL SW       : STD_LOGIC_VECTOR(9 DOWNTO 0) := (OTHERS => '0');
    SIGNAL ldr_in   : STD_LOGIC := '0';
    SIGNAL temp_in  : STD_LOGIC := '0';
    SIGNAL luz_out, vent_out : STD_LOGIC;
    SIGNAL LEDG     : STD_LOGIC_VECTOR(9 DOWNTO 0);
    SIGNAL HEX0, HEX1, HEX2, HEX3 : STD_LOGIC_VECTOR(6 DOWNTO 0);
    SIGNAL DP0, DP1, DP2, DP3     : STD_LOGIC;
BEGIN
    clk <= NOT clk AFTER T_CLK / 2 WHEN NOT fin ELSE '0';

    DUT : ENTITY work.top_system
        GENERIC MAP (DIVISOR_LENTO => 8)     -- Modo lento acelerado para simular
        PORT MAP (
            clk => clk, rst_n => rst_n, SW => SW,
            ldr_in => ldr_in, temp_in => temp_in,
            luz_out => luz_out, vent_out => vent_out, LEDG => LEDG,
            HEX0_D => HEX0, HEX1_D => HEX1, HEX2_D => HEX2, HEX3_D => HEX3,
            HEX0_DP => DP0, HEX1_DP => DP1, HEX2_DP => DP2, HEX3_DP => DP3);

    PROCESS
        VARIABLE errores, pruebas : INTEGER := 0;
        VARIABLE fallas_prueba    : INTEGER;
        VARIABLE togg             : INTEGER;
        VARIABLE prev             : STD_LOGIC;

        PROCEDURE ciclos(n : INTEGER) IS
        BEGIN
            FOR i IN 1 TO n LOOP
                WAIT UNTIL rising_edge(clk);
            END LOOP;
        END PROCEDURE;

        PROCEDURE chequear(cond : BOOLEAN; msg : STRING) IS
        BEGIN
            IF NOT cond THEN
                errores := errores + 1;
                fallas_prueba := fallas_prueba + 1;
                REPORT "FALLA: " & msg SEVERITY ERROR;
            END IF;
        END PROCEDURE;

        PROCEDURE actuadores(luz, vent : STD_LOGIC; msg : STRING) IS
        BEGIN
            ciclos(LAT);
            chequear(luz_out = luz AND vent_out = vent AND LEDG(0) = luz AND LEDG(1) = vent, msg);
        END PROCEDURE;

        PROCEDURE iniciar_prueba IS
        BEGIN
            fallas_prueba := 0;
            pruebas := pruebas + 1;
        END PROCEDURE;

        PROCEDURE cerrar_prueba(nombre : STRING) IS
        BEGIN
            IF fallas_prueba = 0 THEN
                REPORT nombre & " ... PASA" SEVERITY NOTE;
            ELSE
                REPORT nombre & " ... FALLA" SEVERITY ERROR;
            END IF;
        END PROCEDURE;
    BEGIN
        -- ================= T1: reset inicial =================
        iniciar_prueba;
        ciclos(5);
        chequear(luz_out = '0' AND vent_out = '0', "T1 actuadores apagados en reset");
        chequear(HEX3 = hex_to_7seg(x"0") AND HEX2 = hex_to_7seg(x"0") AND
                 HEX1 = hex_to_7seg(x"0") AND HEX0 = hex_to_7seg(x"0"), "T1 displays 00 00");
        chequear(DP0 = '1' AND DP3 = '1', "T1 puntos decimales apagados");
        rst_n <= '1';
        cerrar_prueba("T1 Reset inicial");

        -- ================= T2: modo manual =================
        iniciar_prueba;
        SW(9) <= '0';
        SW(0) <= '1'; actuadores('1', '0', "T2 SW0 -> luz");
        SW(1) <= '1'; actuadores('1', '1', "T2 SW0+SW1 -> luz+vent");
        SW(0) <= '0'; actuadores('0', '1', "T2 SW1 -> vent");
        ldr_in <= '1'; temp_in <= '1';
        SW(1) <= '0'; actuadores('0', '0', "T2 sensores ignorados en manual");
        chequear(LEDG(9) = '0', "T2 indicador auto apagado");
        chequear(LEDG(2) = '1' AND LEDG(3) = '1', "T2 LEDs de sensores");
        cerrar_prueba("T2 Modo manual");

        -- ================= T3: automático con sensores GPIO =================
        iniciar_prueba;
        ldr_in <= '0'; temp_in <= '0';
        SW(9) <= '1'; SW(1 DOWNTO 0) <= "11";      -- switches no deben influir
        actuadores('0', '0', "T3 sin oscuridad ni calor");
        chequear(LEDG(9) = '1', "T3 indicador auto encendido");
        ldr_in <= '1';  actuadores('1', '0', "T3 oscuro -> luz");
        temp_in <= '1'; actuadores('1', '1', "T3 oscuro+calor -> luz+vent");
        ldr_in <= '0';  actuadores('0', '1', "T3 calor -> vent");
        temp_in <= '0'; actuadores('0', '0', "T3 condiciones normales");
        cerrar_prueba("T3 Automatico con sensores (GPIO)");

        -- ================= T4: automático con sensores simulados =================
        iniciar_prueba;
        SW(4) <= '1'; ldr_in <= '1'; temp_in <= '1';   -- GPIO ignorado con SW4 = 1
        SW(3 DOWNTO 2) <= "00"; actuadores('0', '0', "T4 SW3..2 = 00");
        SW(3 DOWNTO 2) <= "01"; actuadores('1', '0', "T4 SW2 -> luz");
        SW(3 DOWNTO 2) <= "10"; actuadores('0', '1', "T4 SW3 -> vent");
        SW(3 DOWNTO 2) <= "11"; actuadores('1', '1', "T4 SW3..2 -> luz+vent");
        cerrar_prueba("T4 Automatico con sensores simulados (SW4)");

        -- ================= T5: vista de puertos en displays =================
        iniciar_prueba;
        SW(7) <= '1';
        ciclos(LAT);
        -- Entrada = 1000_1111 (modo, calor, oscuro, SW1, SW0) = 8F, salida = 83
        chequear(HEX3 = hex_to_7seg(x"8") AND HEX2 = hex_to_7seg(x"F"), "T5 HEX3..2 = entrada 8F");
        chequear(HEX1 = hex_to_7seg(x"8") AND HEX0 = hex_to_7seg(x"3"), "T5 HEX1..0 = salida 83");
        SW(7) <= '0';
        cerrar_prueba("T5 Vista de puertos (SW7)");

        -- ================= T6: modo lento =================
        iniciar_prueba;
        SW(8) <= '1';
        SW(3 DOWNTO 2) <= "00";
        ciclos(LAT / 2);                               -- con ce/8 aún no da tiempo
        chequear(luz_out = '1', "T6 en modo lento la CPU aun no reacciono");
        ciclos(8 * LAT);
        chequear(luz_out = '0' AND vent_out = '0', "T6 en modo lento reacciona tras 8x");
        togg := 0; prev := LEDG(8);
        FOR i IN 1 TO 400 LOOP
            WAIT UNTIL rising_edge(clk);
            IF LEDG(8) /= prev THEN togg := togg + 1; prev := LEDG(8); END IF;
        END LOOP;
        chequear(togg >= 10, "T6 latido LEDG8 activo");
        SW(8) <= '0';
        cerrar_prueba("T6 Modo lento (SW8)");

        -- ================= T7: reset en funcionamiento =================
        iniciar_prueba;
        SW(3 DOWNTO 2) <= "11";
        actuadores('1', '1', "T7 precondicion luz+vent");
        rst_n <= '0';
        WAIT FOR 1 ns;
        chequear(luz_out = '0' AND vent_out = '0', "T7 actuadores a 0 con reset");
        ciclos(3);
        chequear(HEX3 = hex_to_7seg(x"0") AND HEX2 = hex_to_7seg(x"0"), "T7 PC = 00");
        rst_n <= '1';
        actuadores('1', '1', "T7 se recupera tras el reset");
        cerrar_prueba("T7 Reset en funcionamiento");

        IF errores = 0 THEN
            REPORT "tb_top_system: " & INTEGER'IMAGE(pruebas) & "/" & INTEGER'IMAGE(pruebas)
                & " pruebas PASAN, 0 errores" SEVERITY NOTE;
        ELSE
            REPORT "tb_top_system: " & INTEGER'IMAGE(errores) & " errores" SEVERITY FAILURE;
        END IF;
        fin <= TRUE;
        WAIT;
    END PROCESS;
END sim;
