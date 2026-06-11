//+------------------------------------------------------------------+
//|                                                       Types.mqh  |
//|                              SMCO Phase 1 — shared data types    |
//+------------------------------------------------------------------+
#ifndef SMCO_TYPES_MQH
#define SMCO_TYPES_MQH

enum ENUM_SIGNAL_MODE
  {
   SIGNAL_PLACEHOLDER = 0,
   SIGNAL_SMC         = 1
  };

enum ENUM_SL_MODE
  {
   SL_ATR   = 0,
   SL_FIXED = 1
  };

enum ENUM_SIZE_MODE
  {
   SIZE_FIXED_LOT = 0,
   SIZE_RISK_PCT  = 1
  };

enum ENUM_TRADE_DIR
  {
   DIR_BOTH      = 0,
   DIR_BUY_ONLY  = 1,
   DIR_SELL_ONLY = 2
  };

enum ENUM_TP_MODE
  {
   TP_FIXED_POINTS = 0,
   TP_RR_RATIO     = 1
  };

enum ENUM_LOG_LEVEL
  {
   LOG_DEBUG = 0,
   LOG_INFO  = 1,
   LOG_TRADE = 2
  };

enum ENUM_SIGNAL_DIR
  {
   SIG_NONE = 0,
   SIG_BUY  = 1,
   SIG_SELL = 2
  };

struct SignalResult
  {
   ENUM_SIGNAL_DIR direction;
   bool            valid;
   string          reason;
   datetime        signalTime;
   double          slHint;
   double          tpHint;
  };

struct RiskDecision
  {
   bool            approved;
   string          rejectReason;
   ENUM_SIGNAL_DIR direction;
   double          lot;
   double          slPrice;
   double          tpPrice;
   double          slDistance;
  };

struct OrderRequest
  {
   ENUM_SIGNAL_DIR direction;
   double          lot;
   double          sl;
   double          tp;
   string          comment;
  };

struct TradeRecord
  {
   bool     success;
   ulong    ticket;
   int      errorCode;
   string   message;
   datetime time;
  };

#endif
