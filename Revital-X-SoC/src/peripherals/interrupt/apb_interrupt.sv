`include "peripherals_pkg.sv"
import interrupt_pkg::*;

module apb_interrupt
#(
    // Each interrupt-controller register is 32 bits.  A 12-bit APB address
    // provides a 4-KiB register space.
    parameter APB_ADDR_WIDTH = 12
)
(
    input  logic                      HCLK,
    input  logic                      HRESETn,
    input  logic [APB_ADDR_WIDTH-1:0] PADDR,
    input  logic               [31:0] PWDATA,
    input  logic                      PWRITE,
    input  logic                      PSEL,
    input  logic                      PENABLE,
    output logic               [31:0] PRDATA,
    output logic                      PREADY,
    output logic                      PSLVERR,

    input  logic                      i2c0,
    input  logic                      i2c1,
    input  logic                      spi,
    input  logic                      tc0,
    input  logic                      to0,
    input  logic                      tc1,
    input  logic                      to1,
    input  logic                      uart,
    input  logic                      gpio,

    output logic                      irq_valid
);

    // ------------------------------------------------------------------------
    // Fixed-priority interrupt-source mapping.  The arbiter scans from bit 0
    // upward, so a smaller claim ID has higher priority:
    //   ID 0: SPI,  ID 1: GPIO/ECG, ID 2: I2C0/SpO2, ID 3: I2C1/temperature
    //   ID 4: TC0,  ID 5: TO0,      ID 6: TC1,       ID 7: TO1, ID 8: UART
    // Timer inputs can remain disabled until their function is defined.
    // ------------------------------------------------------------------------

    // This slave completes every APB access in one access cycle and never
    // signals an address/decode error.
    assign PREADY  = 1'b1;
    assign PSLVERR = 1'b0;

    // enable: software interrupt mask register.
    // pending: latched requests.  An asserted hardware input sets its bit.
    logic [31:0] enable;
    logic [31:0] pending;
    logic [4:0]  claim_id;
    logic [31:0] hw_irq;
    logic has_active_int;
    logic [31:0] active_interrupts;
    logic write_enable;
    logic read_enable;
    logic claim_id_read;

    // Map every source to the claim ID shown above.  The concatenation is
    // exactly 32 bits; bits [31:9] are reserved and forced to zero.
    assign hw_irq = {23'b0, uart, to1, tc1, to0, tc0, i2c1, i2c0, gpio, spi};

    assign active_interrupts = pending & enable;
    assign write_enable      = PSEL && PENABLE &&  PWRITE;
    assign read_enable       = PSEL && PENABLE && !PWRITE;
    assign claim_id_read     = read_enable && (PADDR == REG_INT_CLAIM_ID);
    assign irq_valid         = has_active_int;

    // Combinational fixed-priority arbiter.  No claim_id register is used:
    // this ensures the APB claim response reflects the current highest-priority
    // active request without adding an extra clock of latency.
    always_comb begin
        has_active_int = |active_interrupts;
        claim_id       = 5'd0;

        if (has_active_int) begin
            // Scan low-to-high.  break stops at the first active source, so
            // the lowest claim ID always has the highest priority.
            for (int i = 0; i < 32; i++) begin
                if (active_interrupts[i]) begin
                    claim_id = i[4:0];
                    break;
                end
            end
        end
    end

    // Latch all hardware requests and service APB register accesses.
    // Reading CLAIM_ID acknowledges exactly the ID returned on that read.
    always_ff @(posedge HCLK or negedge HRESETn) 
    begin
        if (!HRESETn) 
        begin
            enable  <= 32'h0;
            pending <= 32'h0;
        end 
        else 
        begin
            if (claim_id_read) 
            begin
                pending <= (pending & ~(32'h1 << claim_id)) | hw_irq;
            end 
            else if (write_enable) 
            begin
                case (PADDR)
                    REG_INT_ENABLE: 
                        enable <= PWDATA;
                    
                    REG_INT_SET_PENDING: 
                        pending <= pending | PWDATA | hw_irq;

                    REG_INT_CLR_PENDING: 
                        pending <= (pending & ~PWDATA) | hw_irq;
                    
                    default: ;
                endcase
            end 
            else 
            begin
                pending <= pending | hw_irq;
            end
        end
    end

    // APB read-data mux.  The claim ID is valid only when irq_valid is high;
    // ID 0 is a valid ECG interrupt, so software must use irq_valid to
    // distinguish it from the no-active-interrupt case.
    always_comb
    begin
        PRDATA = 32'h0;
        if(read_enable) 
        begin
            case(PADDR)
                REG_INT_ENABLE:
                    PRDATA = enable;
                REG_INT_PENDING:
                    PRDATA = (pending & enable);
                REG_INT_CLAIM_ID:
                    PRDATA = {27'b0, claim_id};
                default:
                    PRDATA = 32'h0;
            endcase
        end
    end

endmodule
