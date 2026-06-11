//+------------------------------------------------------------------+
//|                                                      Inputs.mqh  |
//|                              SMCO Phase 1 — EA input parameters  |
//+------------------------------------------------------------------+
#ifndef SMCO_INPUTS_MQH
#define SMCO_INPUTS_MQH

#include "../core/Types.mqh"

input group "Signal"
input ENUM_SIGNAL_MODE InpSignalMode   = SIGNAL_PLACEHOLDER;
input int              InpEmaPeriod    = 200;

input group "Risk — Stops & Targets"
input ENUM_SL_MODE     InpSlMode        = SL_ATR;
input int              InpAtrPeriod     = 14;
input double           InpAtrMultiplier = 1.5;
input int              InpFixedSlPoints   = 200;
input ENUM_TP_MODE     InpTpMode        = TP_RR_RATIO;
input int              InpTpPoints      = 400;
input double           InpRrRatio       = 2.0;

input group "Risk — Position Sizing"
input ENUM_SIZE_MODE   InpSizeMode      = SIZE_FIXED_LOT;
input double           InpFixedLot      = 0.01;
input double           InpRiskPercent   = 1.0;
input ENUM_TRADE_DIR   InpTradeDir      = DIR_BOTH;

input group "Risk — Safety"
input double           InpDailyLossPct    = 5.0;
input int              InpMaxConsecLoss   = 3;
input int              InpLossPauseHours  = 2;
input double           InpMinEquity       = 0.0;

input group "Execution"
input int              InpMagicNumber     = 20260611;
input int              InpMaxSpreadPoints = 30;
input int              InpSlippagePoints  = 10;
input int              InpMaxOpenTrades   = 1;
input int              InpCooldownMinutes = 15;
input int              InpMaxRetries      = 3;

input group "Debug"
input bool             InpShowDebugPanel = true;
input ENUM_LOG_LEVEL   InpLogLevel       = LOG_DEBUG;

#endif
