
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_top is
end tb_top;

architecture Behavioral of tb_top is

    signal clk : STD_LOGIC := '0';
    signal rst : STD_LOGIC := '1';
    signal i2c_scl : STD_LOGIC;
    signal i2c_sda : STD_LOGIC := 'H';
    signal led_pwm : STD_LOGIC;

begin

    clk <= not clk after 5 ns;

    DUT : entity work.top
        port map (
            clk => clk,
            rst => rst,
            i2c_scl => i2c_scl,
            i2c_sda => i2c_sda,
            led_pwm => led_pwm
        );

    process
    begin
        rst <= '1';
        wait for 200 ns;

        rst <= '0';

        wait for 3 ms;

        wait;
    end process;

end Behavioral;
