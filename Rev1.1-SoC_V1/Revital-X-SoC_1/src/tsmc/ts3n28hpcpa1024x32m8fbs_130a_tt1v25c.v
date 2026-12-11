//*#**********************************************************************************************/
//*# Software       : TSMC MEMORY COMPILER tsn28hpcprom_2012.02.00.d.130a                           */
//*# Technology     : TSMC 28nm CMOS LOGIC High Performance Compact Mobile Computing Plus 1P10M HKMG CU_ELK 0.9V        */
//*#                                                                                             */
//*# Memory Type    : TSMC 28nm Via Programmable High Density Read-Only Memory SVT periphery */
//*# Library Name   : ts3n28hpcpa1024x32m8fbs (user specify : ts3n28hpcpa1024x32m8fbs)		*/
//*# Library Version: 130a                                                                       */
//*# Generated Time : 2026/09/17, 10:17:49                                                       */
//*#**********************************************************************************************/
//*#                                                                                             */
//*# STATEMENT OF USE                                                                            */
//*#                                                                                             */
//*# This information contains confidential and proprietary information of TSMC.                 */
//*# No part of this information may be reproduced, transmitted, transcribed,                    */
//*# stored in a retrieval system, or translated into any human or computer                      */
//*# language, in any form or by any means, electronic, mechanical, magnetic,                    */
//*# optical, chemical, manual, or otherwise, without the prior written permission               */
//*# of TSMC. This information was prepared for informational purpose and is for                 */
//*# use by TSMC's customers only. TSMC reserves the right to make changes in the                */
//*# information at any time and without notice.                                                 */
//*#                                                                                             */
//*#**********************************************************************************************/
///*******************************************************************************/
//*                                                                              */
//*      Usage Limitation: PLEASE READ CAREFULLY FOR CORRECT USAGE               */
//*                                                                              */
//* The model doesn't support the control enable, data and address signals       */
//* transition at positive clock edge.                                           */
//* Please have some timing delays between control/data/address and clock signals*/
//* to ensure the correct behavior.                                              */
//*                                                                              */
//* Please be careful when using non 2^n  memory.                                */
//* In a non-fully decoded array, a read cycle to a nonexistent address location */
//* does not change the memory array contents but the output becomes unknown.    */
//*                                                                              */
//* In the verilog model, the behavior of unknown clock will corrupt the         */
//* memory data and make output unknown regardless of CEB signal.  But in the    */
//* silicon, the unknown clock at CEB high, the memory and output data will be   */
//* held. The verilog model behavior is more conservative in this condition.     */
//*                                                                              */
//* The model doesn't identify physical column and row address                   */
//*                                                                              */
//* The verilog model provides UNIT_DELAY mode for the fast function simulation. */
//* All timing values in the specification are not checked in the UNIT_DELAY mode*/
//* simulation.                                                                  */
//*                                                                              */
//* Template Version : S_01_53003                                       */
//****************************************************************************** */
//*      Macro Usage       : (+define[MACRO] for Verilog compiliers)             */
//* +UNIT_DELAY : Enable fast function simulation.                          */
//* +NO_WARNING : Disable all runtime warning messages from this model.     */
//* +TSMC_INITIALIZE_MEM : Initialize the memory data in verilog format.         */
//* +TSMC_INITIALIZE_FAULT : Initialize the memory fault data in verilog format. */
//* +TSMC_NO_TESTPINS_WARNING : Disable the wrong test pins connection error     */
//*                             message if necessary.                            */
//****************************************************************************** */

`resetall
`celldefine

`timescale 1ns/1ps
`delay_mode_path
`suppress_faults
`enable_portfaults

`define SRAM_DELAY 0.010

module TS3N28HPCPA1024X32M8FBS
   (A, 
    AM,
    CEBM, BIST,
    CEB, CLK, 
    SLP,
    RTSEL,
    PTSEL,
    TRB,
    Q);

// Parameter declarations
parameter  N = 32;
parameter  W = 1024;
parameter  M = 10;

// Input-Output declarations
   input [M-1:0] A;
   input [1:0] RTSEL;
   input [1:0] PTSEL;
   input [1:0] TRB;
   input CEB;
   input CLK;
   input SLP;
   input [M-1:0] AM;
   input CEBM;
   input BIST;

   output [N-1:0] Q;

`ifdef no_warning
parameter MES_ALL = "OFF";
`else
parameter MES_ALL = "ON";
`endif

  parameter cdeFileInit  = "TS3N28HPCPA1024X32M8FBS.rom.v";

`ifdef TSMC_INITIALIZE_FAULT
   parameter cdeFileFault = "TS3N28HPCPA1024X32M8FBS_fault.cde";
`endif

// Registers
reg [M-1:0] AL;
reg valid_a;
reg valid_ck;
reg valid_slp;
reg [1:0] RTSELL;
reg [1:0] PTSELL;
reg [1:0] TRBL;
wire [N-1:0] QL;
reg EN;

reg RDB;

reg RCLK;

reg CEBL;

wire [M-1:0] bA;
wire [1:0] bRTSEL;
wire [1:0] bPTSEL;
wire [1:0] bTRB;
wire bCLK;
wire bCEB;
wire bSLP;
wire [N-1:0] bQ;
reg [N-1:0] bbQ;
integer i;
integer clk_count;

wire [M-1:0] bAM;
wire bCEBM;
wire CEBBIST,CEBMBIST,NOBIST;

// Read Address
buf sA0 (bA[0], A[0]);
buf sA1 (bA[1], A[1]);
buf sA2 (bA[2], A[2]);
buf sA3 (bA[3], A[3]);
buf sA4 (bA[4], A[4]);
buf sA5 (bA[5], A[5]);
buf sA6 (bA[6], A[6]);
buf sA7 (bA[7], A[7]);
buf sA8 (bA[8], A[8]);
buf sA9 (bA[9], A[9]);

buf sAM0 (bAM[0], AM[0]);
buf sAM1 (bAM[1], AM[1]);
buf sAM2 (bAM[2], AM[2]);
buf sAM3 (bAM[3], AM[3]);
buf sAM4 (bAM[4], AM[4]);
buf sAM5 (bAM[5], AM[5]);
buf sAM6 (bAM[6], AM[6]);
buf sAM7 (bAM[7], AM[7]);
buf sAM8 (bAM[8], AM[8]);
buf sAM9 (bAM[9], AM[9]);

buf sCEBM (bCEBM, CEBM);
buf sBIST (bBIST, BIST);
and sCEBBIST (CEBBIST, !bBIST, !CEB);
and sCEBMBIST (CEBMBIST, bBIST, !CEBM);
buf sNOBIST (NOBIST, !bBIST);

buf sRTSEL0 (bRTSEL[0], RTSEL[0]);
buf sRTSEL1 (bRTSEL[1], RTSEL[1]);
buf sPTSEL0 (bPTSEL[0], PTSEL[0]);
buf sPTSEL1 (bPTSEL[1], PTSEL[1]);
buf sTRB0 (bTRB[0], TRB[0]);
buf sTRB1 (bTRB[1], TRB[1]);

// Output Data
buf sQ0 (Q[0], bQ[0]);
buf sQ1 (Q[1], bQ[1]);
buf sQ2 (Q[2], bQ[2]);
buf sQ3 (Q[3], bQ[3]);
buf sQ4 (Q[4], bQ[4]);
buf sQ5 (Q[5], bQ[5]);
buf sQ6 (Q[6], bQ[6]);
buf sQ7 (Q[7], bQ[7]);
buf sQ8 (Q[8], bQ[8]);
buf sQ9 (Q[9], bQ[9]);
buf sQ10 (Q[10], bQ[10]);
buf sQ11 (Q[11], bQ[11]);
buf sQ12 (Q[12], bQ[12]);
buf sQ13 (Q[13], bQ[13]);
buf sQ14 (Q[14], bQ[14]);
buf sQ15 (Q[15], bQ[15]);
buf sQ16 (Q[16], bQ[16]);
buf sQ17 (Q[17], bQ[17]);
buf sQ18 (Q[18], bQ[18]);
buf sQ19 (Q[19], bQ[19]);
buf sQ20 (Q[20], bQ[20]);
buf sQ21 (Q[21], bQ[21]);
buf sQ22 (Q[22], bQ[22]);
buf sQ23 (Q[23], bQ[23]);
buf sQ24 (Q[24], bQ[24]);
buf sQ25 (Q[25], bQ[25]);
buf sQ26 (Q[26], bQ[26]);
buf sQ27 (Q[27], bQ[27]);
buf sQ28 (Q[28], bQ[28]);
buf sQ29 (Q[29], bQ[29]);
buf sQ30 (Q[30], bQ[30]);
buf sQ31 (Q[31], bQ[31]);

// CLK CEB
buf sCEB (bCEB, CEB);
buf sCLK (bCLK, CLK);
buf sSLP (bSLP, SLP);
buf sCS (CS, !CEB);
assign bQ = bbQ;

wire iCEB = (bBIST) ? bCEBM : bCEB;

wire check_wk2clk = ~iCEB & ~bSLP;

`ifdef UNIT_DELAY
`else
specify
   specparam PATHPULSE$CLK$Q = ( 0, 0.001 );
specparam
tkl = 0.120,
tkh = 0.120,
tcyc = 0.602,
tas = 0.072,
tah = 0.010,
tcs = 0.070,
tch = 0.010,

tslp = 0.602,
tslpwk = 1.141,
tslpwk2clk = 1.244,
tslpq = 0.114,
tslpqh = 0.0,
tslpx = 0.514,
txslp = 0.181,
tqh = 0.0,

tams = 0.075,
tamh = 0.010,
tcms = 0.073,
tcmh = 0.010,
tbists = 0.114,
tbisth = 0.010,
tcd = 0.361,
thold = 0.249;

  $width (negedge CLK, tkl, 0, valid_a);
  $width (posedge CLK, tkh, 0, valid_a);
  $period (negedge CLK &&& CS, tcyc, valid_a);
  $period (posedge CLK &&& CS, tcyc, valid_a);

  $setuphold(edge[0x] bRTSEL[0], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bRTSEL[0], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bRTSEL[0], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bRTSEL[0], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[0x] bRTSEL[1], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bRTSEL[1], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bRTSEL[1], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bRTSEL[1], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[0x] bPTSEL[0], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bPTSEL[0], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bPTSEL[0], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bPTSEL[0], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[0x] bPTSEL[1], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bPTSEL[1], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bPTSEL[1], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bPTSEL[1], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[0x] bTRB[0], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bTRB[0], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bTRB[0], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bTRB[0], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[0x] bTRB[1], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bTRB[1], negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bTRB[1], posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bTRB[1], negedge SLP, 0,txslp, valid_slp);

  $setuphold (posedge CLK &&& NOBIST, posedge CEB, tcs, tch, valid_a);
  $setuphold (posedge CLK &&& NOBIST, negedge CEB, tcs, tch, valid_a);

  $setuphold (posedge CLK &&& BIST, posedge CEBM, tcms, tcmh, valid_a);
  $setuphold (posedge CLK &&& BIST, negedge CEBM, tcms, tcmh, valid_a);

  $setuphold (posedge CLK, posedge BIST, tbists, tbisth, valid_a);
  $setuphold (posedge CLK, negedge BIST, tbists, tbisth, valid_a);

  $setuphold (posedge CLK &&& CEBBIST, posedge A[0], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[0], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[0], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[0], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[1], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[1], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[1], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[1], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[2], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[2], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[2], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[2], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[3], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[3], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[3], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[3], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[4], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[4], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[4], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[4], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[5], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[5], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[5], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[5], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[6], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[6], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[6], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[6], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[7], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[7], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[7], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[7], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[8], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[8], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[8], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[8], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBBIST, posedge A[9], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBBIST, negedge A[9], tas, tah, valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, posedge AM[9], tams, tamh,valid_a);
  $setuphold (posedge CLK &&& CEBMBIST, negedge AM[9], tams, tamh,valid_a);

  $setuphold(negedge CEB &&& ~BIST, negedge SLP, tslpwk,0, valid_slp);
  $setuphold(posedge CEB &&& ~BIST, posedge SLP, 0,tslp, valid_slp);
  $setuphold(negedge CEBM &&& BIST, negedge SLP, tslpwk,0, valid_slp);
  $setuphold(posedge CEBM &&& BIST, posedge SLP, 0,tslp, valid_slp);
  
  $setuphold (posedge CLK &&& check_wk2clk, negedge SLP, tslpwk2clk, 0, valid_slp);
  
  $setuphold(edge[0x] bCLK, posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bCLK, negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bCLK, posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bCLK, negedge SLP, 0,txslp, valid_slp);
  
  $setuphold(edge[0x] bBIST, posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bBIST, negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bBIST, posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bBIST, negedge SLP, 0,txslp, valid_slp);
  
  $setuphold(edge[0x] bCEB &&& ~BIST, posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bCEB &&& ~BIST, negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bCEB &&& ~BIST, posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bCEB &&& ~BIST, negedge SLP, 0,txslp, valid_slp);
  
  $setuphold(edge[0x] bCEBM &&& BIST, posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x0] bCEBM &&& BIST, negedge SLP, 0,txslp, valid_slp);
  $setuphold(edge[1x] bCEBM &&& BIST, posedge SLP, tslpx,0, valid_slp);
  $setuphold(edge[x1] bCEBM &&& BIST, negedge SLP, 0,txslp, valid_slp);
  
  $setuphold (edge[0x] bA[0] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[0] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[0] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[0] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[0] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[0] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[0] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[0] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[1] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[1] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[1] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[1] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[1] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[1] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[1] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[1] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[2] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[2] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[2] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[2] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[2] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[2] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[2] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[2] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[3] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[3] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[3] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[3] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[3] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[3] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[3] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[3] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[4] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[4] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[4] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[4] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[4] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[4] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[4] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[4] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[5] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[5] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[5] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[5] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[5] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[5] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[5] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[5] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[6] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[6] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[6] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[6] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[6] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[6] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[6] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[6] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[7] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[7] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[7] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[7] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[7] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[7] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[7] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[7] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[8] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[8] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[8] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[8] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[8] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[8] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[8] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[8] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[0x] bA[9] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x0] bA[9] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  $setuphold (edge[1x] bA[9] &&& ~BIST, posedge SLP, tslpx, 0, valid_a);
  $setuphold (edge[x1] bA[9] &&& ~BIST, negedge SLP, 0, txslp, valid_a);
  
  $setuphold (edge[0x] bAM[9] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x0] bAM[9] &&& BIST, negedge SLP, 0, txslp,valid_a);
  $setuphold (edge[1x] bAM[9] &&& BIST, posedge SLP, tslpx, 0,valid_a);
  $setuphold (edge[x1] bAM[9] &&& BIST, negedge SLP, 0, txslp,valid_a);


  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[0] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[0] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[0] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[0] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[1] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[1] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[1] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[1] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[2] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[2] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[2] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[2] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[3] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[3] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[3] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[3] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[4] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[4] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[4] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[4] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[5] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[5] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[5] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[5] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[6] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[6] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[6] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[6] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[7] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[7] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[7] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[7] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[8] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[8] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[8] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[8] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[9] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[9] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[9] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[9] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[10] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[10] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[10] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[10] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[11] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[11] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[11] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[11] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[12] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[12] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[12] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[12] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[13] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[13] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[13] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[13] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[14] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[14] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[14] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[14] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[15] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[15] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[15] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[15] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[16] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[16] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[16] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[16] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[17] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[17] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[17] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[17] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[18] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[18] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[18] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[18] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[19] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[19] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[19] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[19] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[20] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[20] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[20] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[20] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[21] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[21] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[21] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[21] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[22] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[22] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[22] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[22] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[23] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[23] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[23] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[23] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[24] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[24] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[24] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[24] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[25] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[25] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[25] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[25] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[26] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[26] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[26] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[26] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[27] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[27] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[27] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[27] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[28] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[28] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[28] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[28] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[29] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[29] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[29] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[29] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[30] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[30] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[30] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[30] +: 1'bx)) = (0,0,tqh,0,tqh,0);
  if (!SLP & !BIST & !CEB) (posedge CLK => (Q[31] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);
  if (!SLP & BIST & !CEBM) (posedge CLK => (Q[31] +: 1'bx)) = (tcd,tcd,thold,tcd,thold,tcd);

  (posedge SLP => (Q[31] +: 1'bx)) = (0,tslpq,0,0,0,tslpq);
  (negedge SLP => (Q[31] +: 1'bx)) = (0,0,tqh,0,tqh,0);

endspecify
`endif

initial
begin
    $readmemh(cdeFileInit, MX.mem, 0, W-1);
    assign EN = 1;
    clk_count = 0;
    RDB = 1'b0;
end

`ifdef TSMC_INITIALIZE_FAULT
initial
   begin
       $readmemh(cdeFileFault, MX.mem_fault, 0, W-1);
   end
`endif //  `ifdef TSMC_INITIALIZE_FAULT

`ifdef TSMC_NO_TESTPINS_WARNING
`else
always @(bCLK or bRTSEL) begin
    if((bRTSEL !== 2'b00) && ($realtime > 0)) begin
        $display("\tError %m : input RTSEL should be set to 2'b00 at simulation time %.1f\n", $realtime);
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end

always @(bCLK or bPTSEL) begin
    if((bPTSEL !== 2'b01) && ($realtime > 0)) begin
        $display("\tError %m : input PTSEL should be set to 2'b01 at simulation time %.1f\n", $realtime);
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end

always @(bCLK or bTRB) begin
    if((bTRB !== 2'b01) && ($realtime > 0)) begin
        $display("\tError %m : input TRB should be set to 2'b01 at simulation time %.1f\n", $realtime);
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end


`endif

always @(bCLK)
   begin
    if (bCLK === 1'bx && bSLP === 1'b0 && bBIST !== 1'bx)
     begin
        if( MES_ALL=="ON" && $realtime != 0)
           $display("\nWarning %m : CLK unknown at %t. >>",$realtime);
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
     end
   else if (bCLK === 1'b1 && RCLK === 1'b0)
     begin
      if (!bBIST) CEBL = bCEB;
      if (bBIST) CEBL = bCEBM;
      if (bBIST === 1'b0 && bCEB === 1'b0 && bSLP === 1'b0 && clk_count ==0)
      begin
        if( MES_ALL=="ON" && $realtime != 0 && ^bA === 1'bx)
            $display("\nWarning %m : A unknown at %t. >>",$realtime);
        AL = bA;
        RDB = #0 ~RDB;
      end
      else if (bBIST === 1'b1 && bCEBM === 1'b0 && bSLP === 1'b0 && clk_count ==0)
      begin
        if( MES_ALL=="ON" && $realtime != 0 && ^bAM === 1'bx)
            $display("\nWarning %m : AM unknown at %t. >>",$realtime);
        AL = bAM;
        RDB = #0 ~RDB;
      end

      if (bCEB === 1'bx && bBIST === 1'b0) 
         begin
            if( MES_ALL=="ON" && $realtime != 0)
            $display("\nWarning %m : CEB unknown at %t. >>",$realtime);
            AL = {M{1'bx}};
         end
      else if (bCEBM === 1'bx && bBIST === 1'b1) 
         begin
            if( MES_ALL=="ON" && $realtime != 0)
            $display("\nWarning %m : CEBM unknown at %t. >>",$realtime);
            AL = {M{1'bx}};
         end
      if ((bBIST === 1'bx) || (bBIST === 1'b1 && bCEBM === 1'bx) || (bBIST=== 1'b0 && bCEB === 1'bx)) AL = {M{1'bx}};
     end // if (bCLK === 1'b1)
     RCLK = bCLK;
   end // always @ (posedge bCLK)

always @(valid_a) AL = {M{1'bx}};

always @(valid_slp) begin
	AL = {M{1'bx}};
    #(`SRAM_DELAY);
	bbQ = {N{1'bx}};
end

always @(bBIST) begin
   if (bBIST === 1'bx) begin
      if( MES_ALL=="ON" && $realtime != 0)
         $display("\nWarning %m BIST unknown at %t. >>", $realtime);
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
   end
end

// input check testpin in standby mode
always @(bSLP or RTSEL[0])
begin
    if(bSLP === 1'b0 && RTSEL[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input RTSEL[0] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end
always @(bSLP or RTSEL[1])
begin
    if(bSLP === 1'b0 && RTSEL[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input RTSEL[1] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end
always @(bSLP or PTSEL[0])
begin
    if(bSLP === 1'b0 && PTSEL[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input PTSEL[0] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end
always @(bSLP or PTSEL[1])
begin
    if(bSLP === 1'b0 && PTSEL[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input PTSEL[1] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end
always @(bSLP or TRB[0])
begin
    if(bSLP === 1'b0 && TRB[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input TRB[0] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end
always @(bSLP or TRB[1])
begin
    if(bSLP === 1'b0 && TRB[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input TRB[1] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end

always @(bSLP or BIST)
begin
    if(bSLP === 1'b0 && BIST === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input BIST high-Z during Normal Mode, Core Unknown at %t.>>", $realtime);
        end
`ifdef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        bbQ = {N{1'bx}};
        #0.01;
        AL = {M{1'bx}};
    end
end
always @(bSLP or CEBM)
begin
    if(bSLP === 1'b0 && CEBM === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input CEBM high-Z during Normal Mode, Core Unknown at %t.>>", $realtime);
        end
`ifdef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        bbQ = {N{1'bx}};
        #0.01;
        AL = {M{1'bx}};
    end
end
always @(bSLP or CLK)
begin
    if(bSLP === 1'b0 && CLK === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input CLK high-Z during Normal Mode, Core Unknown at %t.>>", $realtime);
        end
`ifdef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        bbQ = {N{1'bx}};
        #0.01;
        AL = {M{1'bx}};
    end
end    

always @(bSLP or CEB)
begin
    if(bSLP === 1'b0 && CEB === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input CEB high-Z during Normal Mode, Core Unknown at %t.>>", $realtime);
        end
`ifdef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        bbQ = {N{1'bx}};
        #0.01;
        AL = {M{1'bx}};
    end
end
// input check A, AM in standby mode
always @(bSLP or A[0] or AM[0] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[0] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[0] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[1] or AM[1] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[1] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[1] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[2] or AM[2] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[2] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[2] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[2] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[2] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[3] or AM[3] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[3] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[3] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[3] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[3] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[4] or AM[4] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[4] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[4] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[4] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[4] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[5] or AM[5] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[5] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[5] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[5] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[5] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[6] or AM[6] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[6] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[6] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[6] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[6] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[7] or AM[7] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[7] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[7] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[7] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[7] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[8] or AM[8] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[8] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[8] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[8] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[8] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end
always @(bSLP or A[9] or AM[9] or BIST)
begin
    if(BIST === 1'b0 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && A[9] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[9] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(BIST === 1'b1 || BIST === 1'bz)
    begin
    if(bSLP === 1'b0 && AM[9] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[9] high-Z during Standby Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end

// input check testpin in shut down mode
always @(bSLP)
begin
    if(bSLP === 1'b1 && RTSEL[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input RTSEL[0] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && RTSEL[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input RTSEL[0] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    if(bSLP === 1'b1 && RTSEL[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input RTSEL[1] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && RTSEL[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input RTSEL[1] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    if(bSLP === 1'b1 && PTSEL[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input PTSEL[0] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && PTSEL[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input PTSEL[0] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    if(bSLP === 1'b1 && PTSEL[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input PTSEL[1] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && PTSEL[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input PTSEL[1] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    if(bSLP === 1'b1 && TRB[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input TRB[0] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && TRB[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input TRB[0] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    if(bSLP === 1'b1 && TRB[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input TRB[1] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && TRB[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input TRB[1] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end

// input check CLK in shut down mode
always @(bSLP)
begin
    if(bSLP === 1'b1 && CLK === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input CLK high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && CLK === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input CLK high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end

// input check BIST in shut down mode
always @(bSLP)
begin
    if(bSLP === 1'b1 && BIST === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input BIST high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && BIST === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input BIST high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
end

// input check A, AM in shut down mode
always @(bSLP)
begin
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[0] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[0] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[0] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[0] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[0] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[1] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[1] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[1] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[1] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[1] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[2] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[2] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[2] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[2] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[2] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[2] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[2] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[2] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[3] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[3] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[3] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[3] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[3] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[3] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[3] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[3] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[4] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[4] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[4] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[4] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[4] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[4] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[4] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[4] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[5] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[5] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[5] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[5] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[5] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[5] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[5] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[5] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[6] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[6] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[6] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[6] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[6] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[6] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[6] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[6] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[7] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[7] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[7] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[7] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[7] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[7] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[7] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[7] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[8] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[8] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[8] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[8] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[8] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[8] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[8] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[8] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    if(bBIST === 1'b0)
    begin
    if(bSLP === 1'b1 && A[9] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[9] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && A[9] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input A[9] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
    else if(bBIST === 1'b1)
    begin
    if(bSLP === 1'b1 && AM[9] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[9] high-Z during Shut Down Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    else if(bSLP === 1'b0 && AM[9] === 1'bz)
    begin
        if( MES_ALL=="ON" && $realtime != 0)
        begin
            $display("\nWarning %m input AM[9] high-Z during Wake Up Mode, Core Unknown at %t.>>", $realtime);
        end
`ifndef UNIT_DELAY
        #(`SRAM_DELAY);
`endif
        AL = {M{1'bx}};
        #(`SRAM_DELAY);
	    bbQ = {N{1'bx}};
    end
    end
end

always @(bBIST or bSLP or iCEB)
   begin
    if(bBIST !== 1'bx) 
    begin
      if (bSLP === 1'b1 && iCEB) 
      begin 
         clk_count = 1;
`ifdef UNIT_DELAY
         #(`SRAM_DELAY);
`else
         bbQ = {N{1'bx}};
         #(`SRAM_DELAY);
`endif
         bbQ = #0 {N{1'b0}};
      end
    end
end
   

always @(bBIST or bSLP or iCEB)
begin
      if (bSLP === 1'bx) 
      begin
`ifdef UNIT_DELAY
         #(`SRAM_DELAY);
`endif
	     bbQ = {N{1'bx}};
         if ($realtime > 0) $display("\nWarning %m SLP unknown at %t. >>", $realtime);
      end
      if (bSLP === 1'b1 && (iCEB !== 1'b1 || bBIST === 1'bx) && clk_count == 0)
      begin
`ifdef UNIT_DELAY
         #(`SRAM_DELAY);
`endif
	     bbQ = {N{1'bx}};
         if ($realtime > 0) $display("\nWarning %m Invalid Sleep Mode Sequence at %t. >>", $realtime);
      end
      else if (bSLP === 1'b0 && (iCEB !== 1'b1 || bBIST === 1'bx) && clk_count == 1)
      begin
`ifdef UNIT_DELAY
         #(`SRAM_DELAY);
`endif
	     bbQ = {N{1'bx}};
         if ($realtime > 0) $display("\nWarning %m Invalid Wake Up Sequence at %t. >>", $realtime);
         clk_count = 0;
      end
end

always @(posedge bSLP) begin
    if(iCEB === 1'b1) begin
        clk_count = 1;
        AL = {M{1'bx}};
	    bbQ = #(`SRAM_DELAY) {N{1'b0}};
    end
end

always @(negedge bSLP) begin
    if(iCEB === 1'b1) begin
	    bbQ = {N{1'bx}};
	    clk_count = 0;
    end
end

always @(RDB or QL) 
   begin
      if (clk_count == 0) 
      begin
`ifndef UNIT_DELAY
	     bbQ = {N{1'bx}};
`endif
         #(`SRAM_DELAY) bbQ = QL;
      end
   end

task printMemoryFromTo;   //{ USAGE: inst.printMemoryFromTo (low, high);
    input [31:0] low, high;
begin
    MX.printMemoryFromTo(low,high);
end
endtask //}

task printMemory;   //{ USAGE: inst.printMemory;
begin
    MX.printMemory;
end
endtask //}

TS3N28HPCPA1024X32M8FBS_Int_RArray #(1,W,N,M,MES_ALL) MX (AL,EN,RDB,QL);

endmodule

`disable_portfaults
`nosuppress_faults
`endcelldefine

/*
   The module ports are parameterizable vectors.
*/

module TS3N28HPCPA1024X32M8FBS_Int_RArray (AR,EN,RDB,Q);
parameter Nread = 1;   // Number of Read Ports
parameter Nword = 2;   // Number of Words
parameter Ndata = 1;   // Number of Data Bits / Word
parameter Naddr = 1;   // Number of Address Bits / Word
parameter MES_ALL = "ON";
// Cannot define inputs/outputs as memories
input  EN;                    // Positive Write Enable
input  [Naddr*Nread-1:0] AR;  // Read Address(es)
input  RDB;                   // Read Toggle
output [Ndata*Nread-1:0] Q;   // Output Data Word(s)
reg    [Ndata*Nread-1:0] Q;
reg [Ndata-1:0] mem [Nword-1:0];
reg [Ndata-1:0] mem_fault [Nword-1:0];
reg chgmem;            // Toggled when write to mem
integer address;       // Current address
reg [Naddr-1:0] abuf;  // Address of current port
reg [Ndata-1:0] dbuf;  // Data for current port
integer log;           // Log file descriptor
integer ip, ip2, ib, iw, iwb; // Vector indices


initial begin
   $timeformat (-9, 2, " ns", 9);
   if (log[0] === 1'bx)
      log = 1;
end

// Read memory
always @(RDB or AR) begin //{
    for (ip = 0 ; ip < Nread ; ip = ip + 1) begin //{
        iw = ip * Naddr;
        for (ib = 0 ; ib < Naddr ; ib = ib + 1) begin
            abuf[ib] = AR[iw+ib];
            if (abuf[ib] !== 0 && abuf[ib] !== 1) begin
                ib = Naddr;
            end
        end
        iw = ip * Ndata;
        if (ib == Naddr && abuf < Nword) begin    //{ Read valid address
`ifdef TSMC_INITIALIZE_FAULT
            dbuf = mem[abuf] ^ mem_fault[abuf];
`else
            dbuf = mem[abuf];
`endif
            for (ib = 0 ; ib < Ndata ; ib = ib + 1) begin
                Q[iw+ib] <= dbuf[ib];
            end // for
        end //} valid address
        else begin      //{ Invalid address
            if( MES_ALL=="ON" && $realtime != 0) begin
                $fwrite (log, "\nWarning! Int_RArray instance, %m:",
                       "\n\t Port %0d read address", ip);
            end

            if (ib > Naddr) begin
                if( MES_ALL=="ON" && $realtime != 0) begin
                    $fwrite (log, " unknown");
                end
                else begin 
                    if( MES_ALL=="ON" && $realtime != 0) begin
                        $fwrite (log, " x'%0h' out of range", abuf);
                    end
                end
            end
            if( MES_ALL=="ON" && $realtime != 0) begin
                $fdisplay (log,
                        " at time %t.", $realtime,
                        "\n\t Port %0d outputs set to unknown.", ip);
            end
            for (ib = 0 ; ib < Ndata ; ib = ib + 1) begin
                Q[iw+ib] <= 1'bx;
            end

        end //} invalid address
    end //} for each read port ip
end //} always @(AR)


// Task for displaying contents of a memory
task printMemoryFromTo;   //{ USAGE: inst.printMemoryFromTo (low, high);
    input [31:0] low, high;
    integer i;
begin
    $display ("\n%m: Memory content dump");

    if (low < 0 || low > high || high >= Nword) begin
        $display ("Error! Invalid address range (%0d, %0d).", low, high,
                "\nUsage: %m (low, high);",
                "\n       where low >= 0 and high <= %0d.", Nword-1);
    end
    else begin
        $display ("\n    Address\tValue");
        for (i = low ; i <= high ; i = i + 1) begin
            $display ("%d\t%b", i, mem[i]);
        end
    end
end
endtask //}

task printMemory;   //{ USAGE: inst.printMemory;
    integer i;
begin
    $display ("\n%m: Memory content dump");

    $display ("\n    Address\tValue");
    for (i = 0; i < Nword; i = i + 1) begin
        $display ("%d\t%b", i, mem[i]);
    end
end
endtask //}

endmodule

