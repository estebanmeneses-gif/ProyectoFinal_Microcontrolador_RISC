
LIBRARY ieee;
USE ieee.std_logic_1164.ALL;
USE ieee.numeric_std.ALL;
USE work.pkg_mcu.ALL; 
ENTITY ALU IS
    PORT (
        A       : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Operando A 
        B       : IN STD_LOGIC_VECTOR(7 DOWNTO 0);  -- Operando B 
        ALU_Sel : IN STD_LOGIC_VECTOR(3 DOWNTO 0);  -- Selector de operación
        Result  : OUT STD_LOGIC_VECTOR(7 DOWNTO 0); -- Resultado de 8 bits
        Zero    : OUT STD_LOGIC                     -- '1' si Result = 0x00
    );
END ALU;

ARCHITECTURE behave OF ALU IS
    -- Señales internas en UNSIGNED para poder sumar y restar
    SIGNAL a_uns, b_uns, res_uns : UNSIGNED(7 DOWNTO 0);
BEGIN
    -- Convertimos las entradas
    a_uns <= UNSIGNED(A);
    b_uns <= UNSIGNED(B);

    -- Según ALU_Sel se escoge la operación
    PROCESS (a_uns, b_uns, ALU_Sel)
    BEGIN
        CASE ALU_Sel IS
            WHEN ALU_ADD  => res_uns <= a_uns + b_uns;    -- suma
            WHEN ALU_SUB  => res_uns <= a_uns - b_uns;    -- resta
            WHEN ALU_AND  => res_uns <= a_uns AND b_uns;  -- AND
            WHEN ALU_OR   => res_uns <= a_uns OR b_uns;   -- OR
            WHEN ALU_XOR  => res_uns <= a_uns XOR b_uns;  -- XOR
            WHEN ALU_NOT  => res_uns <= NOT a_uns;        -- niega A
            WHEN ALU_INC  => res_uns <= a_uns + 1;        -- A más 1
            WHEN ALU_DEC  => res_uns <= a_uns - 1;        -- A menos 1
            WHEN ALU_PASB => res_uns <= b_uns;            -- pasa B
            WHEN OTHERS   => res_uns <= (OTHERS => '0');  -- si no es ninguna, da 0
        END CASE;
    END PROCESS;

    -- Salidas
    Result <= STD_LOGIC_VECTOR(res_uns);
    Zero   <= '1' WHEN res_uns = 0 ELSE '0';  -- se usa en los saltos JZ y JNZ
END behave;