LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE work.pkg_mcu.ALL; 

ENTITY Pantallas IS
    PORT (
        sel_vista : IN STD_LOGIC;                     -- escoge qué se ve en los displays
        pc        : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Contador de programa
        ir        : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Instrucción actual
        in_port   : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato del puerto de entrada
        out_port  : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Dato del puerto de salida
        HEX0_D    : OUT STD_LOGIC_VECTOR(6 DOWNTO 0); -- Display 0 
        HEX1_D    : OUT STD_LOGIC_VECTOR(6 DOWNTO 0); -- Display 1
        HEX2_D    : OUT STD_LOGIC_VECTOR(6 DOWNTO 0); -- Display 2
        HEX3_D    : OUT STD_LOGIC_VECTOR(6 DOWNTO 0)  -- Display 3 
    );
END Pantallas;

ARCHITECTURE behave OF Pantallas IS
    SIGNAL izq, der : STD_LOGIC_VECTOR(7 DOWNTO 0);  
BEGIN
    izq <= in_port  WHEN sel_vista = '1' ELSE pc;  -- SW7 en 1: entrada, en 0: PC
    der <= out_port WHEN sel_vista = '1' ELSE ir;  -- SW7 en 1: salida, en 0: IR

    HEX3_D <= hex_to_7seg(izq(7 DOWNTO 4));  -- Parte alta del dato izquierdo
    HEX2_D <= hex_to_7seg(izq(3 DOWNTO 0));  -- Parte baja del dato izquierdo
    HEX1_D <= hex_to_7seg(der(7 DOWNTO 4));  -- Parte alta del dato derecho
    HEX0_D <= hex_to_7seg(der(3 DOWNTO 0));  -- Parte baja del dato derecho
END behave;