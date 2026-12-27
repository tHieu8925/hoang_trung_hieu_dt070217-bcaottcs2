
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lux_processor is
    port (
        raw_data : in STD_LOGIC_VECTOR(15 downto 0);
        duty : out STD_LOGIC_VECTOR(6 downto 0)
    );
end lux_processor;

architecture Behavioral of lux_processor is
begin

    process(raw_data)
        variable value : integer;
    begin
        value := to_integer(unsigned(raw_data));

        if value < 120 then
            duty <= "1100100";
        elsif value < 360 then
            duty <= "1001011";
        elsif value < 720 then
            duty <= "0110010";
        else
            duty <= "0010100";
        end if;
    end process;

end Behavioral;
