@ =============================================================================
@ File: fpga_911_ioctl.s
@ Description: Assembly routine to handle IOCTL calls for configuration of
@              911 BUS, CLOCK, and PINS for an FPGA MAC / ACT Chip subsystem.
@ =============================================================================

.global fpga_911_ioctl
.text
.align 2

@ -----------------------------------------------------------------------------
@ Register Mapping / ABI (Standard ARM Calling Convention)
@ R0 = Base address of the FPGA/MAC Control Block
@ R1 = IOCTL Command ID (e.g., SET_CLK, SET_PINS, START_ACT)
@ R2 = Value / Pointer to configuration data
@ Return (R0) = 0 for Success, -1 for Invalid IOCTL Command
@ -----------------------------------------------------------------------------

@ Hardware Register Offsets (Relative to FPGA Base Address in R0)
.equ REG_911_BUS_CTRL,   0x00   @ 911 Bus Control Register
.equ REG_911_CLK_DIV,    0x04   @ 911 Bus Clock Divider/Config
.equ REG_911_PIN_MUX,    0x08   @ 911 Hardware Pin Mux/Direction
.equ REG_MAC_ACT_CTRL,   0x0C   @ MAC/ACT Activation Control Register

@ IOCTL Command IDs
.equ IOCTL_911_SET_BUS,  0x91101
.equ IOCTL_911_SET_CLK,  0x91102
.equ IOCTL_911_SET_PINS, 0x91103
.equ IOCTL_MAC_ACT_INIT, 0x91104

fpga_911_ioctl:
    PUSH    {R4, R5, LR}            @ Save context

    @ --- IOCTL Command Decoding ---
    LDR     R4, =IOCTL_911_SET_BUS
    CMP     R1, R4
    BEQ     .handle_set_bus

    LDR     R4, =IOCTL_911_SET_CLK
    CMP     R1, R4
    BEQ     .handle_set_clk

    LDR     R4, =IOCTL_911_SET_PINS
    CMP     R1, R4
    BEQ     .handle_set_pins

    LDR     R4, =IOCTL_MAC_ACT_INIT
    CMP     R1, R4
    BEQ     .handle_act_init

    @ Unknown IOCTL Command Fallback
    MOV     R0, #-1                 @ Return -1 (Invalid Command)
    B       .ioctl_exit

@ -----------------------------------------------------------------------------
@ Sub-handlers for specific Hardware Configuration
@ -----------------------------------------------------------------------------

.handle_set_bus:
    @ Configure the 911 Bus parameters
    STR     R2, [R0, #REG_911_BUS_CTRL]
    DSB                             @ Data Synchronization Barrier (Ensure write finishes)
    MOV     R0, #0                  @ Return Success
    B       .ioctl_exit

.handle_set_clk:
    @ Configure the Clock speed / Dividers for the 911 Bus
    STR     R2, [R0, #REG_911_CLK_DIV]
    DSB                             @ Ensure clock settles before processing
    ISB                             @ Instruction Synchronization Barrier
    MOV     R0, #0
    B       .ioctl_exit

.handle_set_pins:
    @ Configure I/O Pin Muxing and routing to the MAC/ACT Chip
    STR     R2, [R0, #REG_911_PIN_MUX]
    DSB
    MOV     R0, #0
    B       .ioctl_exit

.handle_act_init:
    @ Initialize / Trigger Activation Chip through the MAC Layer
    STR     R2, [R0, #REG_911_PIN_MUX]
    LDR     R5, [R0, #REG_MAC_ACT_CTRL]
    ORR     R5, R5, #0x1            @ Assert Enable/Start bit (Bit 0)
    STR     R5, [R0, #REG_MAC_ACT_CTRL]
    DSB
    MOV     R0, #0
    B       .ioctl_exit

.ioctl_exit:
    POP     {R4, R5, PC}            @ Restore registers and return