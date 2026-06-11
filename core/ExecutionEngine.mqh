//+------------------------------------------------------------------+
//|                                               ExecutionEngine.mqh|
//|              SMCO Phase 1 — order construction and submission    |
//+------------------------------------------------------------------+
#ifndef SMCO_EXECUTIONENGINE_MQH
#define SMCO_EXECUTIONENGINE_MQH

#include <Trade\Trade.mqh>

#include "../config/Inputs.mqh"
#include "../utils/Logger.mqh"
#include "../utils/SymbolInfo.mqh"

class CExecutionEngine
  {
private:
   CTrade          m_trade;
   int             m_magic;
   int             m_slippage;
   int             m_maxRetries;
   CSymbolHelper  *m_symbol;
   CLogger        *m_logger;

   ENUM_ORDER_TYPE_FILLING FillingMode(void) const
     {
      const int filling = (int)SymbolInfoInteger(_Symbol, SYMBOL_FILLING_MODE);
      if((filling & SYMBOL_FILLING_FOK) == SYMBOL_FILLING_FOK)
         return ORDER_FILLING_FOK;
      if((filling & SYMBOL_FILLING_IOC) == SYMBOL_FILLING_IOC)
         return ORDER_FILLING_IOC;
      return ORDER_FILLING_RETURN;
     }

   bool              IsRetryableError(const int errorCode) const
     {
      return (errorCode == TRADE_RETCODE_REQUOTE ||
              errorCode == TRADE_RETCODE_PRICE_CHANGED ||
              errorCode == TRADE_RETCODE_PRICE_OFF);
     }

   TradeRecord       Fail(const string message, const int errorCode = 0) const
     {
      TradeRecord record;
      record.success   = false;
      record.ticket    = 0;
      record.errorCode = errorCode;
      record.message   = message;
      record.time      = TimeCurrent();
      if(m_logger != NULL)
         m_logger.Error(message, errorCode);
      return record;
     }

public:
                     CExecutionEngine(void) : m_magic(0), m_slippage(10), m_maxRetries(3),
                                              m_symbol(NULL), m_logger(NULL) {}

   bool              Init(const int magic, const int slippage, const int maxRetries,
                          CSymbolHelper &symbol, CLogger &logger)
     {
      m_magic      = magic;
      m_slippage   = slippage;
      m_maxRetries = maxRetries;
      m_symbol     = GetPointer(symbol);
      m_logger     = GetPointer(logger);

      m_trade.SetExpertMagicNumber(m_magic);
      m_trade.SetDeviationInPoints(m_slippage);
      m_trade.SetTypeFilling(FillingMode());
      m_trade.SetAsyncMode(false);

      if(m_logger != NULL)
         m_logger.Info("ExecutionEngine ready — magic " + IntegerToString(m_magic));
      return true;
     }

   TradeRecord       Execute(const RiskDecision &decision)
     {
      if(!decision.approved)
         return Fail("Execution skipped: " + decision.rejectReason);

      const double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      const double entry = (decision.direction == SIG_BUY) ? ask : bid;

      string stopReason = "";
      if(!m_symbol.ValidateStops(decision.direction, entry,
                                 decision.slPrice, decision.tpPrice, stopReason))
         return Fail("Pre-send stop validation: " + stopReason);

      const double sl = decision.slPrice;
      const double tp = decision.tpPrice;
      const double lot = decision.lot;

      for(int attempt = 0; attempt < m_maxRetries; attempt++)
        {
         ResetLastError();
         bool sent = false;

         if(decision.direction == SIG_BUY)
            sent = m_trade.Buy(lot, _Symbol, 0.0, sl, tp, "SMCO buy");
         else if(decision.direction == SIG_SELL)
            sent = m_trade.Sell(lot, _Symbol, 0.0, sl, tp, "SMCO sell");
         else
            return Fail("Invalid direction");

         if(sent)
           {
            TradeRecord record;
            record.success   = true;
            record.ticket    = m_trade.ResultOrder();
            record.errorCode = 0;
            record.message   = "Order placed";
            record.time      = TimeCurrent();
            if(m_logger != NULL)
               m_logger.Trade("Order OK ticket=" + IntegerToString((int)record.ticket) +
                              " lot=" + DoubleToString(lot, 2));
            return record;
           }

         const int retcode = (int)m_trade.ResultRetcode();
         const int err     = GetLastError();

         if(m_logger != NULL)
            m_logger.Error("Order failed attempt " + IntegerToString(attempt + 1) +
                           " retcode=" + IntegerToString(retcode), err);

         if(!IsRetryableError(retcode) || attempt >= m_maxRetries - 1)
            return Fail("Order rejected retcode=" + IntegerToString(retcode), err);

         Sleep(200);
        }

      return Fail("Order failed after retries", GetLastError());
     }
  };

#endif
