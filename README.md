# FPGA-Implementation-of-Smart-Water-Quality-Monitoring-System

## Overview

This project focuses on designing and implementing a Smart Water Quality Monitoring System using an Arduino and an FPGA. The system integrates three types of sensors:

- **Water Level Sensor:**  Monitors the water level to assess potential flooding or inadequate water supply.
- **MQ-7 Gas Sensor:** Detects carbon monoxide (CO) in the air around the water. It does not measure the water itself, and it must be kept dry.
- **Temperature Sensor (LM35):** Measures temperature. A bare LM35 is not waterproof, so it has to be sealed, for example in a closed metal tube, before it goes into water.

Of these three, only temperature is a standard water quality parameter. A full water quality monitor would add sensors such as pH, turbidity and conductivity.

The Arduino reads the sensors, scales the readings and checks the temperature limit. The FPGA decodes the water and CO levels for two 7-segment displays, checks their thresholds and drives the three warning LEDs. The readings update about once a second.

## Details

## Arduino-FPGA Sensor Integration

### 1. Water Level Sensor

- **Sensor Output Range:** 0 to 800
- **Discretization:** Due to a shortage of available pins on the Arduino, we divide the sensor value by 80 to map the water level into 10 discrete levels (0 to 9), each representing 10% increments. Readings above the top level are held at 9, the highest digit the 7-segment display can show.
  - For example:
    - A sensor value of `680` → `680 / 80 = 8.5` → discretized to `8` (i.e., 80%)
    - This value `8` is sent to the FPGA in 4-bit binary format (`1000`).
- **Display:** The level is shown as one digit on a 7-segment display, so `8` stands for 80%.
- **LED Indicator:** 
  - If the level is 6 or more (`waterLevel > 5`, so 60% and up), the LED turns ON.
  - Otherwise, it remains OFF.

### 2. Carbon Monoxide Gas Sensor

- **Sensor Output Range:** The Arduino reads the sensor voltage as a number from 0 to 1023.
- **Levels:** The reading is divided by 50 to give a level from 0 to 9.
  - Level 1 = readings from 50 to 99
  - Level 2 = readings from 100 to 149
  - ...
  - Level 9 = readings of 450 and above (the level is held at 9, the highest digit the display can show)
- **Not calibrated:** The level is a relative value, not a concentration in ppm (parts per million). The MQ-7 is not linear and every sensor is different. A result in ppm needs the heater cycle and the curve from the datasheet, and a calibration in a known CO concentration.
- **Binary Conversion:** The output level is converted into a 4-bit binary number and sent to the FPGA.
- **Display:** The gas level is shown on a 7-segment display.
- **LED Indicator:** 
  - If the level is **≥ 1**, the LED turns ON as a warning. This is a demonstration threshold, so do not use it as a CO safety alarm.
  - For reference, the US workplace limit (OSHA) is 50 ppm averaged over 8 hours, and NIOSH recommends 35 ppm ([NIOSH Pocket Guide](https://www.cdc.gov/niosh/npg/npgd0105.html)).

### 3. Temperature Sensor

- **Threshold Value:** 30°C
- **Output Logic:**
  - If temperature > 30°C → Arduino sends digital `1`
  - Else → Arduino sends digital `0`
- **LED Indicator:** 
  - LED lights up when the temperature crosses the threshold.

### 4. Arduino to FPGA Wires

| Arduino pins | Signal | Verilog input |
|---|---|---|
| D2, D3, D4, D5 | Water level, bit 3 down to bit 0 | `waterLevel[3:0]` |
| D6, D7, D8, D9 | CO level, bit 3 down to bit 0 | `mq7in[3:0]` |
| D10 | 1 when the temperature is above 30°C | `tempin` |

- **Voltage:** A 5 V Arduino, such as the Uno, drives 5 V on these pins, and many FPGA inputs are rated for about 3.3 V. Check the limits of your board, and use a level shifter or a voltage divider on each wire if needed.
- **Invalid codes:** The display shows a dash for any code from 10 to 15, so a bad code does not look like a reading of 0.

## Simulation

`test_tb.v` checks the outputs of `test.v` for all 512 input combinations. With [Icarus Verilog](https://github.com/steveicarus/iverilog):

```
iverilog -o tb test_tb.v test.v
vvp tb
```

It prints `2560 checks, 0 errors: PASS`.

## Known Limits

- The nine wires change one after another, a few microseconds apart, so the displays, the water LED and the CO LED can pass through a wrong value for a moment.
- Each decision uses a single reading, so an LED can flicker when a value sits near its threshold.
- A disconnected sensor is not detected and can look like a normal reading.
- The pin assignments for the FPGA board are not included.

---

This setup monitors and displays sensor data using a combination of Arduino and FPGA logic.
