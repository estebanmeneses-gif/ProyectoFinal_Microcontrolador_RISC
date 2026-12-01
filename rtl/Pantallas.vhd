-- ============================================================================
-- MÓDULO: Pantallas.vhd
-- DESCRIPCIÓN: Visualización en los displays HEX3..HEX0 de la DE0.
--   SW7 = 0 : HEX3-HEX2 = PC        HEX1-HEX0 = IR   (traza del programa)
--   SW7 = 1 : HEX3-HEX2 = entrada   HEX1-HEX0 = salida (puertos de E/S)
--   Los puntos decimales permanecen apagados.
-- ============================================================================
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL;

ENTITY Pantallas IS
    PORT (
        sel_vista : IN STD_LOGIC;                     -- SW7
        pc        : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        ir        : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        in_port   : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        out_port  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        HEX0_D    : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX1_D    : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX2_D    : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX3_D    : OUT STD_LOGIC_VECTOR(6 DOWNTO 0)
    );
END Pantallas;

ARCHITECTURE behave OF Pantallas IS
    SIGNAL izq, der : STD_LOGIC_VECTOR(7 DOWNTO 0);
BEGIN
    izq <= in_port  WHEN sel_vista = '1' ELSE pc;
    der <= out_port WHEN sel_vista = '1' ELSE ir;

    HEX3_D <= hex_to_7seg(izq(7 DOWNTO 4));
    HEX2_D <= hex_to_7seg(izq(3 DOWNTO 0));
    HEX1_D <= hex_to_7seg(der(7 DOWNTO 4));
    HEX0_D <= hex_to_7seg(der(3 DOWNTO 0));
END behave;
