module ssd1306_disp (
    input wire w_clk,
    input reset_n
    output wire ssd1306_SDA,
    output wire ssd1306_SCL
);

    localparam [6:0] I2C_ADDR = 7'78;

    wire busy;
    reg r_en = 0;
    reg init_done = 0;
    reg [4:0] r_state = 0;
    reg [19:0] r_state2 = 0;
    reg [8:0] r_dat = 0;
    reg [15:0] r_c = 16'hf800;

    reg [31:0] r_bcnt = 0;
    always @(posedge w_clk) r_bcnt <= (busy) ? 0 : r_bcnt + 1;

    // reg [3:0] state;
    // reg [7:0] slave_addr;
    // reg [15:0] i_command;
    // reg i_sub_len;
    // reg [23:0] i_byte_len; //読み込み、書き込みのバイト
    reg [7:0] i_data_write;
    reg dcn=0; //command or data
    reg [12:0] delay=0;
    reg start = 0;
    localparam DELAY_TIME = 50;


    // localparam [3:0] SETUP = 4'd0,
    //                  WRITE_REQ = 4'd1,
    //                  WRITE_SELECT = 4'd2,
    //                  WRITE_FINISH = 4'd3,
    //                  WRITE_COMMAND = 4'd4,
    //                  WRITE_DATA = 4'd5,

    //i2c_master_module
    I2C Mod(.clk(w_clk),.start(start),.DCn(dcn),.Data(i_data_write),.busy(busy),.scl(ssd1306_SCL),.sda(ssd1306_SDA));   //I2C Master

    always @(posedge clk_i) begin
        if(delay != 0) begin
            delay <= delay-1;
        end else begin
            if(busy) begin
                start <= 0;
                delay <= DELAY_TIME;
            end else begin
                case (step)
                    // --- 1. MUX比の設定 (A8h, 3Fh) ---
                0: begin
                    data  <= 8'hA8;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                1: begin
                    data  <= 8'h3F;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 2. ディスプレイオフセットの設定 (D3h, 00h) ---
                2: begin
                    data  <= 8'hD3;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                3: begin
                    data  <= 8'h00;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 3. 表示開始ラインの設定 (40h) ---
                4: begin
                    data  <= 8'h40;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 4. セグメントのリマップ設定 (A1h) ---
                5: begin
                    data  <= 8'hA1;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 5. COM出力のスキャン方向設定 (C8h) ---
                6: begin
                    data  <= 8'hC8;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 6. COMピンのハードウェア構成設定 (DAh, 12h) ---
                7: begin
                    data  <= 8'hDA;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                8: begin
                    data  <= 8'h12; // 多くのOLEDモジュールで推奨される値
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 7. コントラスト設定 (81h, 7Fh) ---
                9: begin
                    data  <= 8'h81;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                10: begin
                    data  <= 8'h7F;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 8. 全画面表示を無効化 (A4h) ---
                11: begin
                    data  <= 8'hA4;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 9. 通常表示モードに設定 (A6h) ---
                12: begin
                    data  <= 8'hA6;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 10. 発振周波数の設定 (D5h, 80h) ---
                13: begin
                    data  <= 8'hD5;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                14: begin
                    data  <= 8'h80;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 11. チャージポンプの有効化 (8Dh, 14h) ---
                15: begin
                    data  <= 8'h8D;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                16: begin
                    data  <= 8'h14;
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                // --- 12. ディスプレイON (AFh) ---
                17: begin
                    data  <= 8'hAF; // 最後にディスプレイをON
                    dcn   <= 0;
                    start <= 1;
                    step  <= step + 1;
                    delay <= DELAY_TIME;
                end
                18:begin
                    if(bank==0)
                        begin
                            DATA<=d[7:0];      //send data from lower bank
                                bank<=1;
                        end
                    else
                        begin	
                                DATA<=d[15:8];      //send data from upper bank
                            addr<=addr+1;       //increment address
                            if(addr==8'b11111111)
                            begin
                            mem=mem+1;    //After reading Mem1, read Mem2
                            addr<=0;      //Reset address
                            end
                            bank<=0;
                        end
                    DCn<=1;
                    Start<=1;
                    delay<=DELAY_TIME;
                    col<=col+1;                //Increment column address
                    if(col==127)
                        begin
                            page<=page+1;        //After 128 columns, change page
                            if(page==7)
                                begin
                                    fps<=1;
                            end 
                        else 
                            begin
                            fps<=0;
                            end
                            step<=8;             //Send page address
                        end
                end
                default: step <= 0; //Setup from the beginning.
                endcase
            end
        end
    end

    //------------------以下はvideo memoryの選択-------------------
    always @(posedge w_clk) if (r_en && !init_done) r_state <= r_state + 1; //初期化終了後stateのカウント開始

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

    reg [8:0] r_init = 0;
    // always @(posedge w_clk) begin
    //     case (r_state)  /////
    //         0: r_init <= {1'b0, 8'h01};  // Software Reset, wait 120msec
    //         1: r_init <= {1'b0, 8'h11};  // Sleep Out, wait 120msec
    //         2: r_init <= {1'b0, 8'h3A};  // Interface Pixel Format
    //         3: r_init <= {1'b1, 8'h55};  // [65K RGB, 16bit/pixel]
    //         4: r_init <= {1'b0, 8'h36};  // Memory Data Accell Control
    //         5: r_init <= {1'b1, 8'h00};  // [000000]
    //         6: r_init <= {1'b0, 8'h21};  // Display Inversion On
    //         7: r_init <= {1'b0, 8'h13};  // Normal Display Mode On
    //         8: r_init <= {1'b0, 8'h29};  // Display On
    //         9: init_done <= 1;
    //     endcase
    //end

    wire [8:0] w_data = (init_done) ? r_dat : r_init;

endmodule

module I2C(
input clk,                     //clock input
input start,                   //start signal
input DCn,                     //1 -> Data/ 0 -> Command
input [7:0]Data,               //8-bit Data
output reg busy=0,             //I2C busy
output reg scl=1,              //Serial clock
output reg sda=1);             //Serial data

parameter IDEL  = 0;
parameter START = 1;
parameter ADDR  = 2;
parameter CBYTE = 3;
parameter DATA  = 4;
parameter STOP  = 5;
parameter T_WAIT= 6;        //=wait_time*clk_frequency  =5us*12MHz 4 これがsclがhighの期間を調整する信号になる

reg DCn_r=0;
reg [2:0]state=0;
reg [3:0]i=0;
reg [3:0]step=0;
reg [12:0]delay=1;
reg [7:0]slave= 8'b01111000;   //slave address(0x78)
reg [7:0]cbyte= 8'b00000000;   //Control byte for command
reg [7:0]dbyte= 8'b01000000;   //Control byte for data
reg [7:0]data=  0;

always @(posedge clk)
begin

if(delay != 1)                 //if delay is not zero, wait for clock cycles specified by delay
begin
 delay<= delay-1;
end else begin                 //if delay is zero, proceed
 case(state)
 IDEL:begin //外部からのスタート信号を待つ
 	scl<=1;
 	sda<=1;
 	if(start) 
 	begin                  //when start signal is recieved,
 	   DCn_r<=DCn;         //fetch data or command?（データ化コマンドか）
 	   data<=Data;         //detch data/command to transmit
 	   busy<=1;            //update busy flag
 	   state<= START;      //start transmission
 	   step<=0;            //sub state = 0    
 	end
      end
      
 START:begin                   //sclがhighの時にsdaをlowにしてstart conditionを作る
 	case(step)
 	0:begin
 	    sda<=0;            //SDA goes low（sclをhighの時にsdaをlowにする）
 	    delay<=T_WAIT;     //wait for T_WAIT cycles
 	    step<=step+1;      
 	  end
 	1:begin
 	    scl<=0;            //SCL goes low
 	    // delay<=T_WAIT;     //Wait for T_WAIT cycles
 	    //step<=step+1;
	    state<=ADDR;       //Start sending address
 	    step<=0;
 	  end
 	// 2:begin
 	//     state<=ADDR;       //Start sending address
 	//     step<=0;
 	//   end
 	endcase
       end

 ADDR:begin //slave_addr(0x78)を送信
 	case(step) 
 	0:begin
 	  if(i<8)              //check if all bits are transmitted
 	  begin
 	      scl<=0;          //SCL goes low
 	      step<=1;
 	  end else if(i==8)    //ACK bit
 	  begin
 	      scl<=0;
 	      sda<=0;
 	      delay<=T_WAIT;
 	      i<=i+1;
 	      step<=2;
 	  end
 	  end
 	1:begin //MSBから順番に送信
 	      sda<=slave[7-i];  //transmit address bit
 	      delay<=T_WAIT-1;
 	      i<=i+1;
 	      step<=2;
 	  end
 	2:begin
 	    if(i<9) 
 	    begin
 	      scl<=1;           //SCL goes high
 	      delay<=T_WAIT;    //Delay(sclがHighを維持する)
 	      step<=0; //次のアドレスビット送信に戻る
 	    end else begin //アドレス送信の終了
 	      scl<=1; 
 	      delay<=T_WAIT;
 	      step<=3;
 	    end
 	  end
 	3:begin //バス開放
 	      scl<=0;           //SCL goes low
 	      sda<=0;
 	      delay<=T_WAIT;    //Delay(sclがlowの時間を維持する)
 	      step<=4;
 	  end
 	4:begin
 	      step<=0; //
 	      i<=0;
 	      state<=CBYTE;     //transmit control byte
 	  end
 	endcase
      end
      
 CBYTE:begin //control_byteの選択（コマンドかデータかを知らせる）
 	case(step)
 	0:begin
 	  if(i<8)
 	  begin
 	      scl<=0;
 	      step<=1;
 	  end else if(i==8)
 	  begin
 	      scl<=0;
 	      sda<=0; //送り終わったらsdaをlowにしてACKを出す
 	      delay<=T_WAIT;
 	      i<=i+1;
 	      step<=2;
 	  end
 	  end
 	1:begin 
        //DCn_r : 1 -> dbyte(データ)、0 -> cbyte(コマンド)
        //MSBから送信
 	      if(DCn_r)
 	      begin
 	      	sda<=dbyte[7-i];
 	      end else begin
 	      	sda<=cbyte[7-i];
 	      end
 	      delay<=T_WAIT-1;
 	      i<=i+1;
 	      step<=2;
 	  end
 	2:begin //
 	    if(i<9)
 	    begin
 	      scl<=1;
 	      delay<=T_WAIT;
 	      step<=0;
 	    end else begin
 	      scl<=1;
 	      delay<=T_WAIT;
 	      step<=3;
 	    end
 	  end
 	3:begin
 	      scl<=0;
 	      sda<=0; //sdaをlowにしてACK想定
 	      delay<=T_WAIT;
 	      step<=4;
 	  end
 	4:begin
 	      step<=0;
 	      i<=0;
 	      state<=DATA;
 	  end
 	
 	endcase
      end
      
 DATA:begin //データの送信
 	case(step)
 	0:begin
 	  if(i<8)
 	  begin
 	      scl<=0;
 	      step<=1;
 	  end else if(i==8)
 	  begin
 	      scl<=0;
 	      sda<=0;
 	      delay<=T_WAIT;
 	      i<=i+1;
 	      step<=2;
 	  end
 	  end
 	1:begin
 	      sda<=data[7-i];
 	      delay<=T_WAIT-1;
 	      i<=i+1;
 	      step<=2;
 	  end
 	2:begin
 	    if(i<9)
 	    begin
 	      scl<=1;
 	      delay<=T_WAIT;
 	      step<=0;
 	    end else begin
 	      scl<=1;
 	      delay<=T_WAIT;
 	      step<=3;
 	    end
 	  end
 	3:begin
 	      scl<=0;
 	      sda<=0;
 	      delay<=T_WAIT;
 	      step<=4;
 	  end
 	4:begin
 	      step<=0;
 	      i<=0;
 	      state<=STOP;
 	  end
 	
 	endcase
      end   
 STOP:begin
 	case(step)
 	0:begin
 	    scl<=1;         //SCL goes high
 	    sda<=0;         //SDA goes low
 	    delay<=T_WAIT;     //Wait
 	    step<=step+1;
 	  end
 	1:begin
 	    state<=IDEL;   //IDLE, SDA goes high
 	    busy<=0;       //Update busy flag
 	    step<=0; 
 	  end
 	endcase
       end    

 endcase
end
end


endmodule