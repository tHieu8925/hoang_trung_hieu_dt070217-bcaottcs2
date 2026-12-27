
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top is
    port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        i2c_scl : out STD_LOGIC;
        i2c_sda : inout STD_LOGIC;
        led_pwm : out STD_LOGIC
    );
end top;

architecture Behavioral of top is

    signal start_i2c : STD_LOGIC;
    signal dev_addr : STD_LOGIC_VECTOR(6 downto 0);
    signal rw : STD_LOGIC;
    signal tx_data : STD_LOGIC_VECTOR(7 downto 0);
    signal rx_data : STD_LOGIC_VECTOR(15 downto 0);
    signal busy : STD_LOGIC;
    signal done : STD_LOGIC;
    signal ack_error : STD_LOGIC;

    signal raw_data : STD_LOGIC_VECTOR(15 downto 0);
    signal data_valid : STD_LOGIC;
    signal duty : STD_LOGIC_VECTOR(6 downto 0);

begin

    I2C_UNIT : entity work.i2c_master
        port map (
            clk => clk,
            rst => rst,
            start => start_i2c,
            dev_addr => dev_addr,
            rw => rw,
            data_in => tx_data,
            data_out => rx_data,
            busy => busy,
            done => done,
            ack_error => ack_error,
            scl => i2c_scl,
            sda => i2c_sda
        );

    SENSOR_UNIT : entity work.bh1750_controller
        port map (
            clk => clk,
            rst => rst,
            busy => busy,
            done => done,
            ack_error => ack_error,
            rx_data => rx_data,
            start => start_i2c,
            dev_addr => dev_addr,
            rw => rw,
            tx_data => tx_data,
            raw_data => raw_data,
            data_valid => data_valid
        );

    LIGHT_UNIT : entity work.lux_processor
        port map (
            raw_data => raw_data,
            duty => duty
        );

    PWM_UNIT : entity work.pwm_controller
        port map (
            clk => clk,
            rst => rst,
            duty => duty,
            pwm_out => led_pwm
        );

end Behavioral;
