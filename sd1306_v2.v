module ssd1306_disp (
    input wire w_clk,
    input reset_n
    output wire ssd1306_SDA,
    output wire ssd1306_SCL
);


    wire busy;
    //reg r_en = 0; request_transmitに置き換わる 
    reg init_done = 0;
    reg [4:0] r_state = 0;
    reg [19:0] r_state2 = 0;
    reg [8:0] r_dat = 0;
    reg [15:0] r_c = 16'hf800;

    reg [31:0] r_bcnt = 0;
    always @(posedge w_clk) r_bcnt <= (busy) ? 0 : r_bcnt + 1;

    localparam [6:0] I2C_ADDR = 7'78;
    localparam [7:0] COMMAND_CNTL = 16'h00,
                     DATA_CNTL = 16'40;

    reg [3:0] state = SET_MUX;
    reg [3:0] next_state;
    reg [7:0] slave_addr;
    reg [15:0] i_control_bit;
    reg [15:0] i_command;
    reg i_sub_len;
    reg [23:0] i_byte_len; //読み込み、書き込みのバイト
    reg [7:0] i_data_write;
    reg request_transmit;

    //i2c_master_module

    //------------------以下はvideo memoryの選択-------------------
    // r_stateの増加はステートマシン内で直接いじるのでここではいらない
    //always @(posedge w_clk) if (!init_done) r_state <= r_state + 1; //初期化終了後stateのカウント開始
    always @(posedge w_clk)
        if (!init_done) begin
            r_en <= (r_cnt > 1000000 && !busy && r_bcnt > 1000000);
        end else begin
            r_en <= (!busy);
        end

    always @(posedge w_clk)
        if (r_en && init_done) begin
            r_state2 <= (r_state2==115210) ? 0 : r_state2 + 1; // 11 + 240x240*2 = 11 + 115200 = 115211
        end

    reg [7:0] r_x = 0;
    reg [7:0] r_y = 0;
    always @(posedge w_clk)
        if (r_en && init_done && r_state2[0] == 1) begin
            r_x <= (r_state2 < 11 || r_x == 239) ? 0 : r_x + 1;
            r_y <= (r_state2 < 11) ? 0 : (r_x == 239) ? r_y + 1 : r_y;
        end

    wire [7:0] w_nx = 239 - r_x;
    wire [7:0] w_ny = 239 - r_y;
    assign w_raddr = (`LCD_ROTATE == 0) ? {r_y, r_x} :  // default
        (`LCD_ROTATE == 1) ? {r_x, w_ny} :  // 90 degree rotation
        (`LCD_ROTATE == 2) ? {w_ny, w_nx} : {w_nx, r_y};  //180 degree, 240 degree rotation

    reg [15:0] r_color = 0;
    always @(posedge w_clk) r_color <= w_rdata;

    //書き込みstate
    always @(posedge w_clk) begin
        case (r_state2)  /////
            0: r_dat <= {1'b0, 8'h2A};  // Column Address Set
            1: r_dat <= {1'b1, 8'h00};  // [0]
            2: r_dat <= {1'b1, 8'h00};  // [0]
            3: r_dat <= {1'b1, 8'h00};  // [0]
            4: r_dat <= {1'b1, 8'd239};  // [239]
            5: r_dat <= {1'b0, 8'h2B};  // Row Address Set
            6: r_dat <= {1'b1, 8'h00};  // [0]
            7: r_dat <= {1'b1, 8'h00};  // [0]
            8: r_dat <= {1'b1, 8'h00};  // [0]
            9: r_dat <= {1'b1, 8'd239};  // [239]
            10: r_dat <= {1'b0, 8'h2C};  // Memory Write
            default: r_dat <= (r_state2[0]) ? {1'b1, r_color[15:8]} : {1'b1, r_color[7:0]};
        endcase
    end

    //初期化state
    //control_bitの送信-> コマンド送信の流れ（control_bit送信の専用ステート、書き込み終了を待つステート、を作成する）
    reg [8:0] r_init = 0;

    localparam [4:0] WRITE_REQ = 5'd0,
                     WRITE_FINISH = 5'd1,
                     SET_MUX = 5'd2,
                     SET_OFFSET = 5'd3,
                     SET_SLINE = 5'd4,
                     SET_SEGMENT = 5'd5,
                     SET_COMOUT = 5'd6,
                     SET_COMPIN = 5'd7,
                     SET_CONTRAST = 5'd8,
                     SET_DISABLE = 5'd9,
                     SET_NORMAL = 5'd10,
                     SET_FREQ = 5'd11,
                     SET_CPUMP = 5'd12,
                     DISPLAY_ON = 5'd13;
                     SETUP_FINISH = 5'd14,

    always @(posedge w_clk) begin
        case (r_state)  /////
            WRITE_REQ begin
                if(busy) begin
                    state <= WRITE_FINISH;
                    request_transmit <= 1'b0;
                end
            end
            WRITE_FINISH begin
                if(!busy) begin
                    state <= next_state;
                end
            end
            SET_MUX: begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_OFFSET;
                request_transmit <= 1'b1;
            end
            SET_OFFSET begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_SLINE;
                request_transmit <= 1'b1;
            end
            SET_SLINE begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_SEGMENT;
                request_transmit <= 1'b1;
            end
            SET_SEGMENT begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_COMOUT;
                request_transmit <= 1'b1;
            end
            SET_COMOUT begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_COMPIN;
                request_transmit <= 1'b1;
            end
            SET_COMPIN begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_CONTRAST;
                request_transmit <= 1'b1;
            end
            SET_CONTRAST begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_DISABLE;
                request_transmit <= 1'b1;
            end
            SET_DISABLE begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_NORMAL;
                request_transmit <= 1'b1;
            end
            SET_NORMAL begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_FREQ;
                request_transmit <= 1'b1;
            end
            SET_FREQ begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SET_CPUMP;
                request_transmit <= 1'b1;
            end
            SET_CPUMP begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= DISPLAY_ON;
                request_transmit <= 1'b1;
            end
            DISPLAY_ON begin
                slave_addr <= {I2C_ADDR, 1'b0};     //LSB denotes write
                i_control_bit <= COMMAND_CNTL;      //command_wite              
                i_sub_len <= 1'b0;                  //0に設定しておくと下位8bitのみがsub_addrで送信される
                i_byte_len <= 23'd16;                //Denotes 1 bytes to read
                i_data_write <= {8'hA8,8'h3F};               //Write 0000_0000
                state <= WRITE_REQ;
                next_state <= SETUP_FINISH;
                request_transmit <= 1'b1;
            end
            SETUP_FINISH begin
                init_done <= 1'b1;
            end
        endcase
    end

    wire [8:0] w_data = (init_done) ? r_dat : r_init;

    //Instantiate daughter modules 
    i2c_master i_i2c_master(.i_clk          (clk_i),                    //input clock to the module @100MHz (or whatever crystal you have on the board)
                            .reset_n        (!rst_i),                  //reset for creating a known start condition
                            .i_addr_w_rw    (slave_addr),       //7 bit address, LSB is the read write bit, with 0 being write, 1 being read
                            .i_sub_addr     (i_control_bit),        //contains sub addr to send to slave, partition is decided on bit_sel
                            .i_sub_len      (i_sub_len),          //denotes whether working with an 8 bit or 16 bit sub_addr, 0 is 8bit, 1 is 16 bit
                            .i_byte_len     (i_byte_len),        //denotes whether a single or sequential read or write will be performed (denotes number of bytes to read or write)
                            .i_data_write   (i_data_write),    //Data to write if performing write action
                            .req_trans      (request_transmit),   //denotes when to start a new transaction

                            /** For Reads **/
                            .data_out       (data_out),
                            .valid_out      (valid_out),

                            /** I2C Lines **/
                            .scl_o          (ssd1306_SCL),                    //i2c clck line, output by this module, 400 kHz
                            .sda_o          (ssd1306_SDA),                    //i2c data line, set to 1'bz when not utilized (resistors will pull it high)

                            /** Comms to Master Module **/
                            .busy           (busy),                    //denotes whether module is currently communicating with a slave
                            .nack           (nack)
                            );  

endmodule