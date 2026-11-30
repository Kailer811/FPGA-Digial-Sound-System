# FPGA Digital Sound System

A Verilog audio-processing project for the **Digilent Basys 3**, using a **Pmod MIC3** for microphone input and a **Pmod DA2** for analogue output. The combined design includes a three-band equaliser, compressor, noise gate, reverb, and delay, with controls on the board's switches and pushbuttons.

> **Main project:** use the `main` branch and open `Comp/compressor/compressor.xpr`. The combined system uses `board2` as its top-level module.

## Contents

- [Project entry point](#project-entry-point)
- [System overview](#system-overview)
- [Hardware and connections](#hardware-and-connections)
- [Build and program](#build-and-program)
- [Using the combined system](#using-the-combined-system)
- [Processing modules](#processing-modules)
- [Standalone projects](#standalone-projects)
- [Repository layout](#repository-layout)
- [Validation and known limitations](#validation-and-known-limitations)
- [Troubleshooting](#troubleshooting)
- [Credits and references](#credits-and-references)

## Project entry point

The combined system lives inside the compressor project:

| Setting | Value |
| --- | --- |
| Vivado project | `Comp/compressor/compressor.xpr` |
| Synthesis top module | `board2` |
| Top-level source | `Comp/compressor/compressor.srcs/sources_1/new/board2.v` |
| Constraints | `Comp/compressor/compressor.srcs/constrs_1/new/cons.xdc` |
| FPGA part | `xc7a35tcpg236-1` |
| Board clock | 100 MHz |
| Recorded tool version | Vivado 2018.2 |

Open the [combined project](Comp/compressor/compressor.xpr) to build the full audio-processing system.

## System overview

The [`board2` top module](Comp/compressor/compressor.srcs/sources_1/new/board2.v) routes samples through the following stages in order:

| Stage | Function | Bypass control |
| --- | --- | --- |
| Microphone input | Captures 12-bit samples from the Pmod MIC3 over SPI | `SW14` requests continuous acquisition |
| Equaliser | Filters low, mid, and high bands and applies independent gains | `BTNU` |
| Compressor | Applies threshold-based attenuation and output smoothing | `BTNR` |
| Noise gate | Uses an envelope, thresholds, and a release state to suppress low-level input | `BTND` |
| Reverb | Mixes the dry signal with six feedback-delay paths | `BTNL` |
| Delay | Adds a separate feedback-delay effect after reverb | `BTNC` |
| DAC output | Serialises the processed 12-bit value for the Pmod DA2 | Always connected to the selected output |

Each processing stage has a bypass multiplexer. Multiple effects can be selected together, and their order remains fixed.

The microphone and DAC use unsigned 12-bit values. The equaliser and effects convert around a midpoint of **2048** for signed processing, then convert back for output. The combined DAC wrapper sends the **same mono signal to both DAC channels**.

## Hardware and connections

### Requirements

- Digilent Basys 3 FPGA board.
- Pmod MIC3 microphone module.
- Pmod DA2 DAC module.
- USB programming cable and suitable board power.
- An appropriate external amplifier or powered audio input connected to the DAC output, or an oscilloscope for measurement.
- AMD/Xilinx Vivado with support for the Artix-7 `xc7a35tcpg236-1`.

The DA2 provides analogue DAC outputs; the FPGA's digital Pmod pins are not speaker outputs.

### Pmod wiring

The combined project's [`cons.xdc`](Comp/compressor/compressor.srcs/constrs_1/new/cons.xdc) maps the microphone to **JA** and the DAC to **JC**.

| Peripheral pin | Signal | Basys 3 connector | FPGA package pin | Top-level port |
| --- | --- | --- | --- | --- |
| MIC3 pin 1 | Chip select | JA1 | J1 | `cs` |
| MIC3 pin 2 | Not connected | JA2 | — | — |
| MIC3 pin 3 | Serial data to FPGA | JA3 | J2 | `miso` |
| MIC3 pin 4 | Serial clock from FPGA | JA4 | G2 | `sclk` |
| DA2 pin 1 | Synchronisation / chip select | JC1 | K17 | `sync_dac` |
| DA2 pin 2 | Channel A data | JC2 | M18 | `sdata_dac` |
| DA2 pin 3 | Channel B data | JC3 | N17 | `sdata_dac2` |
| DA2 pin 4 | Serial clock | JC4 | P18 | `sclk_dac` |

Connect pin 5 of each Pmod to ground and pin 6 to the corresponding **3.3 V** supply. Check connector orientation before powering the board.

The system clock is mapped to package pin **W5** with a **10 ns** clock constraint. These connections describe the supplied Basys 3 configuration; another board requires matching device and pin constraints.

## Build and program

### 1. Clone the repository

```bash
git clone --branch main https://github.com/Kailer811/FPGA-Digial-Sound-System.git
cd FPGA-Digial-Sound-System
```

For an existing clean checkout:

```bash
git switch main
```

Keep the repository's directory structure intact. The Vivado projects reference sources in neighbouring folders.

### 2. Open the combined project

In Vivado, choose **Open Project** and select:

```text
Comp/compressor/compressor.xpr
```

Alternatively, from the repository root in a terminal with Vivado on its path:

```bash
vivado Comp/compressor/compressor.xpr
```

The project files record **Vivado 2018.2**. If opening them in a newer release, keep a copy before accepting a project upgrade and rebuild the generated outputs.

### 3. Check project settings

Before running synthesis:

1. Confirm the target part is `xc7a35tcpg236-1`.
2. Confirm the **design top** is `board2`.
3. Confirm `cons.xdc` under the compressor project's `constrs_1/new/` folder is active.
4. Resolve missing source paths using the files in this checkout.
5. Check that the equaliser and effects sources referenced from `Eq/` and `Fx_unit/` are present.

Use the project's source list. Adding every Verilog file in the repository to one project can introduce duplicate module definitions from the standalone implementations.

The combined project's saved simulation top is `board`, while its synthesis top is `board2`. For simulation, add a testbench for the intended design and select that testbench as the simulation top.

### 4. Generate a fresh bitstream

Run:

1. **Run Synthesis**
2. **Run Implementation**
3. Review timing, utilisation, and design-rule reports.
4. **Generate Bitstream**, once the design and constraints have been checked.

After a successful build, the combined project generates its bitstream at:

```text
Comp/compressor/compressor.runs/impl_1/board2.bit
```

Review the reports from your own build before programming the board. Older build products may not match the current source; see [validation and known limitations](#validation-and-known-limitations).

### 5. Program the board

Connect and power the Basys 3, then use **Hardware Manager → Open Target → Auto Connect → Program Device**. Select the bitstream produced by your checked build.

JTAG programming configures the FPGA for the current powered session; this procedure does not program non-volatile configuration flash.

## Using the combined system

These controls apply to the **combined `board2` design on `main`**. Standalone projects use different mappings.

### Initial setup

1. Start with `SW0`–`SW14` low.
2. Set **SW15 high**, then return it low to assert and release reset.
3. Set **SW14 high** to request continuous microphone acquisition.
4. Leave all processing stages bypassed initially and check the microphone-to-DAC path.
5. Press one effect button at a time to enable its stage.

The five effect-selection states reset to off. Button inputs pass through toggle logic with a nominal 5 ms debounce interval at 100 MHz.

### Pushbuttons and global switches

| Control | Action |
| --- | --- |
| `SW15` | Active-high reset; leave low during operation |
| `SW14` | Continuous microphone read request |
| `BTNU` | Toggle equaliser |
| `BTNR` | Toggle compressor |
| `BTND` | Toggle noise gate |
| `BTNL` | Toggle reverb |
| `BTNC` | Toggle delay |
| `SW13` | No active user control in the combined processing path |

**BTNC is the delay toggle in the combined design, not reset.**

### Equaliser settings

| Band | Switch pair |
| --- | --- |
| Low | `SW1:SW0` |
| Mid | `SW3:SW2` |
| High | `SW5:SW4` |

Read each pair with the higher-numbered switch first:

| Pair value | Gain selection |
| --- | --- |
| `00` | Unity: 8 / 8 = 1× |
| `10` | Boost: 15 / 8 = 1.875× |
| `01` or `11` | Mute that band |

These are the gains coded in `Eq/main.v`; some source comments use approximate values. Boosting bands can cause the output limiter to clip.

### Compressor settings

| Switch | Low | High |
| --- | --- | --- |
| `SW6` | Shift parameter `Ratio = 3` | Shift parameter `Ratio = 1` |
| `SW7` | Base threshold = 2700 | Base threshold = 1700 |

The compressor applies additional thresholds at the base threshold plus **400** and **1200**. It reduces the excess using right shifts based on `Ratio`. These controls are implementation parameters, not calibrated dB thresholds or conventional ratio labels such as 3:1.

### Noise-gate settings

| `SW10:SW8` | Open threshold |
| --- | --- |
| `000` | 2000 |
| `001` | 2100 |
| `010` | 2600 |
| `011` | 3000 |
| `100` | 3400 |
| `101` | 3600 |
| `110` or `111` | 3000 |

The close threshold is 95% of the open threshold. These are raw digital values, not calibrated sound-pressure levels.

| `SW12:SW11` | Envelope release coefficient |
| --- | --- |
| `00` | `24'h000FFE` |
| `01` | `24'h000FFA` |
| `10` | `24'h000F80` |
| `11` | `24'h000400` |

The gate also uses a separate release counter driven by `sample_tick`. Actual release duration depends on the sample timing; the approximate times in comments should not be treated as measured specifications.

### Displays

The seven-segment display indicates enabled stages: **E** for equaliser, **C** for compressor, **G** for gate, and **r**, **d**, or **F** for reverb, delay, or both effects.

The 16 LEDs compare the final unsigned sample against increasing thresholds. They show the raw sample level, so they may light around the signal's DC midpoint; they are not a calibrated loudness meter.

## Processing modules

| Component | Main files | Implementation |
| --- | --- | --- |
| Microphone interface | `Pmod/mic3.v`; project-local copies | SPI receiver with a 12-bit sample output and `new_data` strobe |
| Equaliser | `Eq/main.v`, `equaliser.v`, three `*_band_fir.v` files | Three 32-tap FIR bands, independent gains, summed and limited output |
| Compressor | `Comp/compressor/compressor.srcs/sources_1/new/compression4.v` | Piecewise threshold attenuation with smoothed output |
| Noise gate | Compressor project's `gate.v`, `envelope_detector.v`, `ControlLogic.v`, `AudioGate_Core.v` | Envelope detection, hysteresis, and closed/open/releasing states; closed output is midpoint 2048 |
| Reverb | Effects project's `Fx_unit.v` | Predelay and six parallel feedback-delay lines mixed with the dry signal |
| Delay | Effects project's `delay_fx.v` and `delay.v` | Circular-buffer delay with feedback and dry/wet mixing |
| DAC wrapper | Compressor project's `amp2.v` and `da2.v` | Sends changed output values to the DAC and mirrors the data to both channels |

Reverb uses a predelay setting of **720 samples** and delay depths of **1499, 1999, 2383, 2801, 3251, and 3529 samples**. The separate delay uses **96,000 samples**.

Delay duration is **buffer depth ÷ actual sample rate**. The current combined top does not use the included 48 kHz divider to schedule microphone reads, so comments such as “2 seconds at 48 kHz” describe a conditional calculation, not an established operating rate.

## Standalone projects

| Purpose | Project path | Design top |
| --- | --- | --- |
| Full combined chain | `Comp/compressor/compressor.xpr` | `board2` |
| Reverb / delay development | `Fx_unit/Fx_unit/Fx_unit.xpr` | `fx_top` |
| Noise-gate development | `Gate/gate.xpr` | `Top` |
| Microphone-to-DAC test | `Pmod/pmod_test/pmod_test.xpr` | `pmod_test` |
| DAC experiments | `test/test.xpr`, `da2_trial/test/test.xpr` | `board` |

Useful differences:

- **`fx_top`:** SW0 requests acquisition, SW1 selects reverb, SW2 selects delay, and BTNC resets. Delay takes priority when both effect switches are high; this top does not cascade the two effects.
- **Standalone gate:** SW7 enables acquisition/output, SW5 selects gating versus bypass, SW2:SW0 select the threshold, SW4:SW3 select the release coefficient, and BTNC resets. Its threshold constants differ from the combined design.
- **Pmod test:** SW0 requests acquisition and BTNC resets. The source declares `btnR` but does not implement the intended single-read path.

## Repository layout

| Directory | Contents |
| --- | --- |
| [`Comp/`](Comp) | Compressor experiments and the combined Vivado project |
| [`Eq/`](Eq) | Equaliser wrapper, three FIR filters, and supporting modules |
| [`Gate/`](Gate) | Standalone noise-gate project |
| [`Fx_unit/`](Fx_unit) | Effects project, delay buffers, gain, mixing, and filter modules |
| [`Pmod/`](Pmod) | Peripheral interfaces and microphone-to-DAC test project |
| [`test/`](test), [`da2_trial/`](da2_trial) | DAC development projects |

Vivado `.srcs/` folders contain design sources and constraints. The `.runs/`, `.cache/`, `.hw/`, and `.sim/` folders contain generated or session-specific material. Open the `.xpr` project and regenerate outputs rather than treating archived run files as the authoritative source.

## Validation and known limitations

The combined design has recorded FPGA programming: the [archived Vivado log](https://github.com/Kailer811/FPGA-Digial-Sound-System/blob/daef60564a6b0f64c5204cd68e7c7e85c7f80de6/Comp/compressor/vivado.log#L2361-L2365) selects `board2.bit`, runs `program_hw_devices`, and reports a successful startup status. This records programming of the FPGA; it does not establish timing closure or complete functional verification.

The observations below come from the reviewed RTL and historical reports. They are not a fresh build or hardware test of the merged `main` branch.

- **Archived timing failures:** the combined project's [routed timing report](https://github.com/Kailer811/FPGA-Digial-Sound-System/blob/daef60564a6b0f64c5204cd68e7c7e85c7f80de6/Comp/compressor/compressor.runs/impl_1/board2_timing_summary_routed.rpt), dated 8 November 2025, reports **WNS −8.968 ns** and states that timing constraints are not met. It also lists clock/constraint coverage issues. A generated bitstream is not evidence of timing closure.
- **Undriven read signal:** `board2` assigns `read = single | sw[14]`, but `single` has no driver. SW14 high forces the request high; SW14 low does not provide a defined stop/single-read behaviour.
- **Clock initialisation:** the microphone SPI divider has no explicit reset or initial value in several top modules. RTL simulation can remain unknown unless initialisation is addressed.
- **Sample scheduling:** the equaliser FIRs shift their histories on the FPGA clock, and `compression4` does not use its `sample_valid` input. Filter response and processing timing need validation against the actual acquisition rate.
- **Effects initialisation and routing:** `delay.v` has no buffer-clearing or output-valid mechanism. In `Fx_unit.v`, the low-pass outputs are calculated but not used by the feedback gains. The reverb and delay memories are not cleared by the top-level reset.
- **Project duplication:** several folders contain modules with the same names but different interfaces or constants. Preserve each project's intended source set.
- **No automated verification suite:** the reviewed tree contains no dedicated simulation testbench suite or CI workflow. The DAC experiment projects are hardware designs, not an automated test suite.

For further development, first establish a defined reset and acquisition path, then verify bypass operation, effect behaviour, sample timing, resource use, and timing closure.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Project files are missing | Confirm your checkout includes the merged `main` branch and the complete source folders |
| Vivado cannot find sources | Keep the complete directory layout and repair project paths using the matching files |
| Duplicate module definitions | Use the selected project's source list; remove unintended copies from other projects |
| No microphone data | Check reset, acquisition switch, JA wiring, SPI clock, and the undriven `single` signal |
| No analogue output | Check JC wiring, DAC output connection, and the bypass path before enabling effects |
| EQ mutes unexpectedly | Pair values `01` and `11` mute the corresponding band |
| Gate seems slow to close | Check the actual sample rate, release coefficient, and sample-driven close counter |
| LEDs light in a quiet room | The combined LED display compares unsigned samples, including their DC offset |
| Simulation remains `X` | Check divider initialisation, reset coverage, undriven signals, and uninitialised delay memory |
| A bitstream builds but behaves inconsistently | Review fresh timing and DRC reports; the archived combined build does not meet timing |
| Controls differ from this README | Confirm the selected top module; standalone projects use different controls |

## Credits and references

The Pmod interface headers credit **Yigit Suoglu** and identify the interface code as **CERN-OHL-W**. Preserve those source notices. No repository-wide licence file was present in the reviewed source snapshot.

Hardware references:

- [Digilent Pmod MIC3 reference manual](https://digilent.com/reference/_media/reference/pmod/pmodmic3/pmodmic3_rm.pdf)
- [Digilent Pmod DA2 reference manual](https://digilent.com/reference/_media/pmod:pmod:pmodda2_rm.pdf)
- [Digilent Basys 3 master constraints](https://github.com/Digilent/digilent-xdc/blob/master/Basys-3-Master.xdc)
