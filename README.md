
# Lab 4 – Custom AXI-Lite IP

## Overview

In this lab, I used Vivado to build two custom AXI4-Lite peripherals for the Zybo Z7. I wrote C programs in Vitis to control a 16-bit multiplier and a first-in, first-out (FIFO) buffer from the ARM processor.

## Design Summary

I wrote the multiplier in Verilog and packaged it as an AXI4-Lite IP. I then packaged the block RAM (BRAM) FIFO from Lab 3 as a second IP. I connected both IPs and the AXI BRAM Controller to the Zynq Processing System through the AXI Interconnect.

### Vivado Block Diagram
<img width="987" height="456" alt="Screenshot 2026-12-18 231157" src="https://github.com/user-attachments/assets/4427ede7-5084-471f-afd6-5356e7fdbe6b" />


## Verification and Results

My multiplier testbench checked 32 input pairs, from 1 × 1 through 32 × 32. In Vitis, I wrote a program to store each 32-bit product in BRAM, read all 32 entries back, and compare them with the expected results.

I pushed five 16-bit words into the FIFO and read them back in the same order, from 0x1111 to 0x5555. I then filled the FIFO and attempted a 33rd write. The count stayed at 32, and the full flag was set. After I reset the FIFO, the count returned to zero. The serial terminal displayed ALL PASS (0 errors), confirming that the FIFO was working as intended.

### PuTTY Terminal Output
<img width="1212" height="721" alt="Screenshot 2026-12-18 230950" src="https://github.com/user-attachments/assets/30816145-b291-4f5a-ab31-d5f9ea1cb16c" />


### problems 
This lab came with a mountain of issues the second I got into the task portion of the lab. Writing the needed registers. This was solved after much bashing my head, by simply following your zoom lecture line by line. 

### references 
Lab manual
Recorded zoom lecture 
Chatgpt 
