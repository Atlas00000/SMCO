//+------------------------------------------------------------------+
//|                                                    RiskEngine.mqh|
//|              SMCO Phase 1 — sizing, SL/TP, and safety gates    |
//+------------------------------------------------------------------+
#ifndef SMCO_RISKENGINE_MQH
#define SMCO_RISKENGINE_MQH

#include "../config/Inputs.mqh"
#include "../core/StateManager.mqh"
#include "../utils/Logger.mqh"
#include "../utils/SymbolInfo.mqh"

class CRiskEngine
  {
private:
   int             m_magic;
   int             m_atrHandle;
   bool            m_isNetting;
   CStateManager  *m_state;
   CSymbolHelper  *m_symbol;
   CLogger        *m_logger;

   RiskDecision    Reject(const string reason) const
     {
      RiskDecision decision;
      decision.approved     = false;
      decision.rejectReason = reason;
      decision.direction    = SIG_NONE;
      decision.lot          = 0.0;
      decision.slPrice      = 0.0;
      decision.tpPrice      = 0.0;
      decision.slDistance   = 0.0;
      return decision;
     }

   int             CountOpenPositions(void) const
     {
      int count = 0;
      for(int i = PositionsTotal() - 1; i >= 0; i--)
        {
         const ulong ticket = PositionGetTicket(i);
         if(ticket == 0)
            continue;
         if(PositionGetString(POSITION_SYMBOL) != _Symbol)
            continue;
         if((int)PositionGetInteger(POSITION_MAGIC) != m_magic)
            continue;
         count++;
        }
      return count;
     }

   bool            HasOppositePosition(const ENUM_SIGNAL_DIR direction) const
     {
      if(!m_isNetting)
         return false;
      if(!PositionSelect(_Symbol))
         return false;
      if((int)PositionGetInteger(POSITION_MAGIC) != m_magic)
         return false;

      const long posType = PositionGetInteger(POSITION_TYPE);
      if(direction == SIG_BUY && posType == POSITION_TYPE_SELL)
         return true;
      if(direction == SIG_SELL && posType == POSITION_TYPE_BUY)
         return true;
      return false;
     }

   bool            IsDirectionAllowed(const ENUM_SIGNAL_DIR direction) const
     {
      if(direction == SIG_BUY && InpTradeDir == DIR_SELL_ONLY)
         return false;
      if(direction == SIG_SELL && InpTradeDir == DIR_BUY_ONLY)
         return false;
      return true;
     }

   double          CalcSlDistance(void) const
     {
      const double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);

      if(InpSlMode == SL_ATR && m_atrHandle != INVALID_HANDLE)
        {
         double atrBuf[];
         ArraySetAsSeries(atrBuf, true);
         if(CopyBuffer(m_atrHandle, 0, 1, 1, atrBuf) == 1 && atrBuf[0] > 0.0)
            return atrBuf[0] * InpAtrMultiplier;
        }

      return InpFixedSlPoints * point;
     }

   double          CalcTpDistance(const double slDistance) const
     {
      const double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      if(InpTpMode == TP_FIXED_POINTS)
         return InpTpPoints * point;
      return slDistance * InpRrRatio;
     }

   double          CalcLotSize(const double slDistance) const
     {
      if(InpSizeMode == SIZE_FIXED_LOT)
         return m_symbol.NormalizeLot(InpFixedLot);

      if(slDistance <= 0.0)
         return 0.0;

      const double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
      const double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
      if(tickSize <= 0.0 || tickValue <= 0.0)
         return 0.0;

      const double moneyPerLot = (slDistance / tickSize) * tickValue;
      if(moneyPerLot <= 0.0)
         return 0.0;

      const double riskMoney = AccountInfoDouble(ACCOUNT_BALANCE) * InpRiskPercent / 100.0;
      return m_symbol.NormalizeLot(riskMoney / moneyPerLot);
     }

public:
                     CRiskEngine(void) : m_magic(0), m_atrHandle(INVALID_HANDLE),
                                         m_isNetting(true), m_state(NULL),
                                         m_symbol(NULL), m_logger(NULL) {}

   bool              Init(const int magic, const bool isNetting,
                          CStateManager &state, CSymbolHelper &symbol, CLogger &logger)
     {
      m_magic     = magic;
      m_isNetting = isNetting;
      m_state     = GetPointer(state);
      m_symbol    = GetPointer(symbol);
      m_logger    = GetPointer(logger);

      m_atrHandle = iATR(_Symbol, PERIOD_CURRENT, InpAtrPeriod);
      if(m_atrHandle == INVALID_HANDLE)
        {
         if(m_logger != NULL)
            m_logger.Error("Failed to create ATR handle", GetLastError());
         return false;
        }

      if(m_logger != NULL)
         m_logger.Info("RiskEngine ready — account mode: " + (m_isNetting ? "netting" : "hedging"));
      return true;
     }

   void              Shutdown(void)
     {
      if(m_atrHandle != INVALID_HANDLE)
        {
         IndicatorRelease(m_atrHandle);
         m_atrHandle = INVALID_HANDLE;
        }
     }

   RiskDecision      Evaluate(const SignalResult &signal)
     {
      if(!signal.valid || signal.direction == SIG_NONE)
         return Reject("No signal");

      if(!IsDirectionAllowed(signal.direction))
         return Reject("Trade direction not permitted");

      if(m_state != NULL)
         m_state.EnsureDayStart();

      if(InpMinEquity > 0.0 && AccountInfoDouble(ACCOUNT_EQUITY) < InpMinEquity)
         return Reject("Equity below minimum");

      if(m_state != NULL && m_state.IsDailyLossBreached(InpDailyLossPct))
         return Reject("Daily loss breaker");

      if(m_state != NULL && m_state.IsLossPauseActive())
         return Reject("Consecutive loss pause");

      if(m_state != NULL && m_state.IsCooldownActive())
         return Reject("Cooldown active");

      if(m_symbol.SpreadPoints() > InpMaxSpreadPoints)
         return Reject("Spread too wide: " + IntegerToString(m_symbol.SpreadPoints()));

      if(CountOpenPositions() >= InpMaxOpenTrades)
         return Reject("Max open trades reached");

      if(HasOppositePosition(signal.direction))
         return Reject("Opposite position exists (netting)");

      const double slDistance = CalcSlDistance();
      if(slDistance <= 0.0)
         return Reject("Invalid SL distance");

      const double tpDistance = CalcTpDistance(slDistance);
      const double lot        = CalcLotSize(slDistance);
      if(lot <= 0.0)
         return Reject("Invalid lot size");

      const double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      const double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);

      RiskDecision decision;
      decision.approved     = true;
      decision.rejectReason = "";
      decision.direction    = signal.direction;
      decision.lot          = lot;
      decision.slDistance   = slDistance;

      if(signal.direction == SIG_BUY)
        {
         decision.slPrice = m_symbol.NormalizePrice(ask - slDistance);
         decision.tpPrice = m_symbol.NormalizePrice(ask + tpDistance);
        }
      else
        {
         decision.slPrice = m_symbol.NormalizePrice(bid + slDistance);
         decision.tpPrice = m_symbol.NormalizePrice(bid - tpDistance);
        }

      string stopReason = "";
      const double entry = (signal.direction == SIG_BUY) ? ask : bid;
      if(!m_symbol.ValidateStops(signal.direction, entry, decision.slPrice, decision.tpPrice, stopReason))
        {
         if(m_logger != NULL)
            m_logger.Error("Stop validation failed: " + stopReason);
         return Reject(stopReason);
        }

      if(m_logger != NULL)
         m_logger.Debug("Risk approved — lot=" + DoubleToString(lot, 2) +
                        " SL=" + DoubleToString(decision.slPrice, _Digits) +
                        " TP=" + DoubleToString(decision.tpPrice, _Digits));

      return decision;
     }
  };

#endif
