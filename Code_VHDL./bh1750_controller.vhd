
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity bh1750_controller is
    generic (
        CLK_FREQ : integer := 100000000
    );
    port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        busy : in STD_LOGIC;
        done : in STD_LOGIC;
        ack_error : in STD_LOGIC;
        rx_data : in STD_LOGIC_VECTOR(15 downto 0);
        start : out STD_LOGIC;
        dev_addr : out STD_LOGIC_VECTOR(6 downto 0);
        rw : out STD_LOGIC;
        tx_data : out STD_LOGIC_VECTOR(7 downto 0);
        raw_data : out STD_LOGIC_VECTOR(15 downto 0);
        data_valid : out STD_LOGIC
    );
end bh1750_controller;

architecture Behavioral of bh1750_controller is

    type state_type is (
        POWER_START, POWER_BUSY, POWER_DONE,
        WAIT_POWER,
        RESET_START, RESET_BUSY, RESET_DONE,
        MEASURE_START, MEASURE_BUSY, MEASURE_DONE,
        WAIT_MEASURE,
        READ_START, READ_BUSY, READ_DONE
    );

    signal state : state_type := POWER_START;
    signal start_reg : STD_LOGIC := '0';
    signal rw_reg : STD_LOGIC := '0';
    signal tx_reg : STD_LOGIC_VECTOR(7 downto 0) := x"01";
    signal raw_reg : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');
    signal valid_reg : STD_LOGIC := '0';

    signal delay_count : integer range 0 to 18000000 := 0;

begin

    start <= start_reg;
    dev_addr <= "0100011";
    rw <= rw_reg;
    tx_data <= tx_reg;
    raw_data <= raw_reg;
    data_valid <= valid_reg;

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= POWER_START;
                start_reg <= '0';
                rw_reg <= '0';
                tx_reg <= x"01";
                raw_reg <= (others => '0');
                valid_reg <= '0';
                delay_count <= 0;
            else
                valid_reg <= '0';

                case state is

                    when POWER_START =>
                        tx_reg <= x"01";
                        rw_reg <= '0';
                        start_reg <= '1';
                        state <= POWER_BUSY;

                    when POWER_BUSY =>
                        if busy = '1' then
                            start_reg <= '0';
                            state <= POWER_DONE;
                        end if;

                    when POWER_DONE =>
                        if done = '1' then
                            delay_count <= 0;
                            state <= WAIT_POWER;
                        end if;

                    when WAIT_POWER =>
                        if delay_count >= CLK_FREQ / 1000 then
                            state <= RESET_START;
                        else
                            delay_count <= delay_count + 1;
                        end if;

                    when RESET_START =>
                        tx_reg <= x"07";
                        rw_reg <= '0';
                        start_reg <= '1';
                        state <= RESET_BUSY;

                    when RESET_BUSY =>
                        if busy = '1' then
                            start_reg <= '0';
                            state <= RESET_DONE;
                        end if;

                    when RESET_DONE =>
                        if done = '1' then
                            state <= MEASURE_START;
                        end if;

                    when MEASURE_START =>
                        tx_reg <= x"10";
                        rw_reg <= '0';
                        start_reg <= '1';
                        state <= MEASURE_BUSY;

                    when MEASURE_BUSY =>
                        if busy = '1' then
                            start_reg <= '0';
                            state <= MEASURE_DONE;
                        end if;

                    when MEASURE_DONE =>
                        if done = '1' then
                            delay_count <= 0;
                            state <= WAIT_MEASURE;
                        end if;

                    when WAIT_MEASURE =>
                        if delay_count >= 18000000 then
                            state <= READ_START;
                        else
                            delay_count <= delay_count + 1;
                        end if;

                    when READ_START =>
                        rw_reg <= '1';
                        start_reg <= '1';
                        state <= READ_BUSY;

                    when READ_BUSY =>
                        if busy = '1' then
                            start_reg <= '0';
                            state <= READ_DONE;
                        end if;

                    when READ_DONE =>
                        if done = '1' then
                            if ack_error = '0' then
                                raw_reg <= rx_data;
                                valid_reg <= '1';
                            end if;
                            delay_count <= 0;
                            state <= WAIT_MEASURE;
                        end if;

                    when others =>
                        state <= POWER_START;

                end case;
            end if;
        end if;
    end process;

end Behavioral;
