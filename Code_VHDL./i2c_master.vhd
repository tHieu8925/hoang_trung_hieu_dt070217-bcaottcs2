
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity i2c_master is
    generic (
        CLK_FREQ : integer := 100000000;
        I2C_FREQ : integer := 100000
    );
    port (
        clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        start : in STD_LOGIC;
        dev_addr : in STD_LOGIC_VECTOR(6 downto 0);
        rw : in STD_LOGIC;
        data_in : in STD_LOGIC_VECTOR(7 downto 0);
        data_out : out STD_LOGIC_VECTOR(15 downto 0);
        busy : out STD_LOGIC;
        done : out STD_LOGIC;
        ack_error : out STD_LOGIC;
        scl : out STD_LOGIC;
        sda : inout STD_LOGIC
    );
end i2c_master;

architecture Behavioral of i2c_master is

    constant HALF_DIV : integer := CLK_FREQ / (I2C_FREQ * 2);

    type state_type is (
        IDLE,
        START_A,
        START_B,
        BIT_LOW,
        BIT_HIGH,
        BIT_END,
        ACK_LOW,
        ACK_HIGH,
        ACK_END,
        READ_LOW,
        READ_HIGH,
        READ_END,
        MACK_LOW,
        MACK_HIGH,
        MACK_END,
        STOP_A,
        STOP_B,
        STOP_C
    );

    signal state : state_type := IDLE;

    signal clk_count : integer range 0 to HALF_DIV-1 := 0;
    signal tick : STD_LOGIC := '0';

    signal scl_reg : STD_LOGIC := '1';
    signal sda_low : STD_LOGIC := '0';

    signal addr_byte : STD_LOGIC_VECTOR(7 downto 0);
    signal tx_byte : STD_LOGIC_VECTOR(7 downto 0);
    signal rx_byte : STD_LOGIC_VECTOR(7 downto 0);
    signal rx_data : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');

    signal bit_index : integer range 0 to 7 := 7;
    signal byte_index : integer range 0 to 1 := 0;

    signal addr_phase : STD_LOGIC := '1';
    signal master_ack : STD_LOGIC := '0';

    signal busy_reg : STD_LOGIC := '0';
    signal done_reg : STD_LOGIC := '0';
    signal error_reg : STD_LOGIC := '0';

begin

    scl <= scl_reg;
    sda <= '0' when sda_low = '1' else 'Z';

    data_out <= rx_data;
    busy <= busy_reg;
    done <= done_reg;
    ack_error <= error_reg;

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                clk_count <= 0;
                tick <= '0';
            else
                if clk_count = HALF_DIV - 1 then
                    clk_count <= 0;
                    tick <= '1';
                else
                    clk_count <= clk_count + 1;
                    tick <= '0';
                end if;
            end if;
        end if;
    end process;

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state <= IDLE;
                scl_reg <= '1';
                sda_low <= '0';
                busy_reg <= '0';
                done_reg <= '0';
                error_reg <= '0';
                rx_data <= (others => '0');
                bit_index <= 7;
                byte_index <= 0;
                addr_phase <= '1';
                master_ack <= '0';
            else
                done_reg <= '0';

                if tick = '1' then
                    case state is

                        when IDLE =>
                            scl_reg <= '1';
                            sda_low <= '0';
                            busy_reg <= '0';

                            if start = '1' then
                                busy_reg <= '1';
                                error_reg <= '0';
                                addr_byte <= dev_addr & rw;
                                bit_index <= 7;
                                addr_phase <= '1';
                                state <= START_A;
                            end if;

                        when START_A =>
                            scl_reg <= '1';
                            sda_low <= '1';
                            state <= START_B;

                        when START_B =>
                            scl_reg <= '0';
                            tx_byte <= addr_byte;
                            bit_index <= 7;
                            state <= BIT_LOW;

                        when BIT_LOW =>
                            scl_reg <= '0';
                            if tx_byte(bit_index) = '0' then
                                sda_low <= '1';
                            else
                                sda_low <= '0';
                            end if;
                            state <= BIT_HIGH;

                        when BIT_HIGH =>
                            scl_reg <= '1';
                            state <= BIT_END;

                        when BIT_END =>
                            scl_reg <= '0';
                            if bit_index = 0 then
                                state <= ACK_LOW;
                            else
                                bit_index <= bit_index - 1;
                                state <= BIT_LOW;
                            end if;

                        when ACK_LOW =>
                            scl_reg <= '0';
                            sda_low <= '0';
                            state <= ACK_HIGH;

                        when ACK_HIGH =>
                            scl_reg <= '1';
                            if to_X01(sda) /= '0' then
                                error_reg <= '1';
                            end if;
                            state <= ACK_END;

                        when ACK_END =>
                            scl_reg <= '0';

                            if error_reg = '1' then
                                state <= STOP_A;
                            elsif addr_phase = '1' then
                                addr_phase <= '0';

                                if rw = '0' then
                                    tx_byte <= data_in;
                                    bit_index <= 7;
                                    state <= BIT_LOW;
                                else
                                    byte_index <= 0;
                                    bit_index <= 7;
                                    state <= READ_LOW;
                                end if;
                            else
                                state <= STOP_A;
                            end if;

                        when READ_LOW =>
                            scl_reg <= '0';
                            sda_low <= '0';
                            state <= READ_HIGH;

                        when READ_HIGH =>
                            scl_reg <= '1';
                            rx_byte(bit_index) <= to_X01(sda);
                            state <= READ_END;

                        when READ_END =>
                            scl_reg <= '0';

                            if bit_index = 0 then
                                if byte_index = 0 then
                                    rx_data(15 downto 8) <= rx_byte(7 downto 1) & to_X01(sda);
                                    master_ack <= '0';
                                else
                                    rx_data(7 downto 0) <= rx_byte(7 downto 1) & to_X01(sda);
                                    master_ack <= '1';
                                end if;

                                state <= MACK_LOW;
                            else
                                bit_index <= bit_index - 1;
                                state <= READ_LOW;
                            end if;

                        when MACK_LOW =>
                            scl_reg <= '0';

                            if master_ack = '0' then
                                sda_low <= '1';
                            else
                                sda_low <= '0';
                            end if;

                            state <= MACK_HIGH;

                        when MACK_HIGH =>
                            scl_reg <= '1';
                            state <= MACK_END;

                        when MACK_END =>
                            scl_reg <= '0';
                            sda_low <= '0';

                            if byte_index = 0 then
                                byte_index <= 1;
                                bit_index <= 7;
                                state <= READ_LOW;
                            else
                                state <= STOP_A;
                            end if;

                        when STOP_A =>
                            scl_reg <= '0';
                            sda_low <= '1';
                            state <= STOP_B;

                        when STOP_B =>
                            scl_reg <= '1';
                            sda_low <= '1';
                            state <= STOP_C;

                        when STOP_C =>
                            scl_reg <= '1';
                            sda_low <= '0';
                            busy_reg <= '0';
                            done_reg <= '1';
                            state <= IDLE;

                        when others =>
                            state <= IDLE;

                    end case;
                end if;
            end if;
        end if;
    end process;

end Behavioral;
