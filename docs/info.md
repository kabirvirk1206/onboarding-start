## How it works

This is a PWM controller that you set up over SPI. The chip listens on a write-only SPI bus (Mode 0). Each write is 16 bits: 1 bit for read/write, 7 bits for the address, and 8 bits of data. There are five registers:

- 0x00 turns on outputs uo_out[7:0]
- 0x01 turns on outputs uio_out[7:0]
- 0x02 switches uo_out[7:0] to PWM
- 0x03 switches uio_out[7:0] to PWM
- 0x04 sets the duty cycle (0x00 is off, 0xFF is fully on)

An output only does anything if it's turned on. If PWM is also on for that pin, it outputs a 3 kHz PWM signal. Otherwise it just stays high. The clock is 10 MHz.

## How to test

SCLK goes on ui_in[0], COPI on ui_in[1], and nCS on ui_in[2]. Write to the registers, then watch uo_out and uio_out.