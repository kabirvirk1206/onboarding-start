![](../../workflows/gds/badge.svg) ![](../../workflows/docs/badge.svg) ![](../../workflows/test/badge.svg) ![](../../workflows/fpga/badge.svg)

# UWASIC Digital Onboarding: SPI-Controlled PWM Peripheral

My digital onboarding project for [UWASIC](https://docs.uwasic.com/s/onboarding), the University of Waterloo ASIC design team. It's a Tiny Tapeout design: an SPI slave writes five control registers, and a PWM block uses them to drive 16 outputs. Written in Verilog, verified with cocotb, and taken through the Tiny Tapeout GDS flow in GitHub Actions.

## Results

| Metric | Value | How measured |
|---|---|---|
| cocotb tests | 3 of 3 pass (`test_spi`, `test_pwm_freq`, `test_pwm_duty`) | `make` in `test/` (Icarus Verilog + cocotb 1.9.2), and the `test` workflow in Actions |
| PWM frequency | 3 kHz within ±1% (design value 3004.8 Hz) | `test_pwm_freq`: time between two rising edges must be 2970 to 3030 Hz |
| PWM duty | 50% within ±1% at duty 0x80 | `test_pwm_duty`: high time over period must be 49 to 51% |
| Duty edge cases | 0x00 always low, 0xFF always high | `test_pwm_duty` samples the output every clock for about one PWM period at each |
| GDS | hardened | `gds` workflow passes on the final commit |

## How it works

```
 ui_in[0] SCLK ─┐      ┌───────────────┐  5 registers  ┌──────────────┐  uo_out[7:0]
 ui_in[1] COPI ─┼─────▶│ spi_peripheral │──────────────▶│ pwm_peripheral│─────────────▶
 ui_in[2] nCS  ─┘      │  (10 MHz clk)  │               │ 3 kHz, 8-bit  │  uio_out[7:0]
                       └───────────────┘               └──────────────┘─────────────▶
```

- **SPI slave (`src/spi_peripheral.v`, mine).** SPI mode 0, write only. SCLK, COPI and nCS each go through a two-flop synchronizer into the 10 MHz clock domain, then edge detection. Data shifts in on SCLK rising edges. When nCS rises, a frame is committed only if it was exactly 16 bits, the R/W bit is 1 (write) and the address is a real register. Anything else is ignored.
- **PWM (`src/pwm_peripheral.v`, from the UWASIC template).** 10 MHz ÷ (13 × 256) ≈ 3004.8 Hz. An output is on only if its enable bit is set; if its PWM bit is also set, it follows the PWM signal instead of staying high. Duty 0xFF is forced to fully on.
- **Top (`src/project.v`, mine).** Wires the pins, the SPI block and the PWM block together.

## Register map

Each SPI frame is 16 bits, MSB first: `[15] R/W (1 = write) | [14:8] address | [7:0] data`.

| Address | Register | Effect |
|---|---|---|
| 0x00 | `en_reg_out_7_0` | Enable `uo_out[7:0]` |
| 0x01 | `en_reg_out_15_8` | Enable `uio_out[7:0]` |
| 0x02 | `en_reg_pwm_7_0` | PWM mode for `uo_out[7:0]` |
| 0x03 | `en_reg_pwm_15_8` | PWM mode for `uio_out[7:0]` |
| 0x04 | `pwm_duty_cycle` | Duty, 0x00 = off, 0xFF = fully on |

All registers reset to 0.

## What the tests check

- **`test_spi`:** writes 0x00 = 0xF0 and 0x01 = 0xCC and checks the outputs; a write to invalid address 0x30 and read frames are ignored (outputs unchanged); then sets PWM mode and a duty cycle.
- **`test_pwm_freq` (mine):** enables PWM on `uo_out[0]` at duty 0x80 and measures the period between rising edges: 3 kHz ±1%.
- **`test_pwm_duty` (mine):** measures high time over period at duty 0x80 (50% ±1%), then checks 0x00 never goes high and 0xFF never goes low.

## Bugs found

- **Simulator couldn't find the SPI file.** The `test` workflow failed after I added the SPI peripheral. Cause: `PROJECT_SOURCES` in `test/Makefile` had quotes around `"spi_peripheral.v"`, so the file wasn't found. Fix: remove the quotes ("Fixed issues in project sources"); the `test` and `gds` workflows have passed since.

## Run the tests

```bash
cd test
pip install -r requirements.txt
make
```

Needs Icarus Verilog. The template's dev container in `.devcontainer/` has everything installed.

## Limits and next steps

- Write only: read frames are ignored rather than returning register values.
- One duty cycle is shared by all 16 outputs.

## Credits

Template, `pwm_peripheral.v`, the SPI test helpers and `test_spi` are from UWASIC's onboarding repo (Leo Qi, Damir Gazizullin), built on the [Tiny Tapeout](https://tinytapeout.com) template. The SPI peripheral, top-level wiring, PWM tests, `info.yaml` and `docs/info.md` are mine.
