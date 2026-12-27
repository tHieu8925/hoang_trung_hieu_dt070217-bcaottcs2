
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pwm_controller is
    generic (
        CLK_FREQ : integer := 100000000;
        PWM_FREQ : integer := 1000
    );
    port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        duty : in STD_LOGIC_VECTOR(6 downto 0);
        pwm_out : out STD_LOGIC
    );
end pwm_controller;

architecture Behavioral of pwm_controller is

    constant PERIOD : integer := CLK_FREQ / PWM_FREQ;

    signal count : integer range 0 to PERIOD - 1 := 0;
    signal duty_value : integer range 0 to 100 := 0;

begin

    duty_value <= to_integer(unsigned(duty));

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                count <= 0;
            elsif count = PERIOD - 1 then
                count <= 0;
            else
                count <= count + 1;
            end if;
        end if;
    end process;

    process(count, duty_value)
    begin
        if count < PERIOD * duty_value / 100 then
            pwm_out <= '1';
        else
            pwm_out <= '0';
        end if;
    end process;

end Behavioral;
