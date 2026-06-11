//+------------------------------------------------------------------+
//|                                                    SymbolInfo.mqh|
//|                    SMCO Phase 1 — symbol helpers & stop validation|
//+------------------------------------------------------------------+
#ifndef SMCO_SYMBOLINFO_MQH
#define SMCO_SYMBOLINFO_MQH

#include "../core/Types.mqh"
#include "../utils/Logger.mqh"

class CSymbolHelper
  {
private:
   string   m_symbol;
   CLogger *m_logger;

   int StopLevelPoints(void) const
     {
      return (int)SymbolInfoInteger(m_symbol, SYMBOL_TRADE_STOPS_LEVEL);
     }

   int FreezeLevelPoints(void) const
     {
      return (int)SymbolInfoInteger(m_symbol, SYMBOL_TRADE_FREEZE_LEVEL);
     }

public:
                     CSymbolHelper(void) : m_symbol(_Symbol), m_logger(NULL) {}

   void              Init(const string symbol, CLogger &logger)
     {
      m_symbol = symbol;
      m_logger = GetPointer(logger);
     }

   double            NormalizePrice(const double price) const
     {
      const int digits = (int)SymbolInfoInteger(m_symbol, SYMBOL_DIGITS);
      return NormalizeDouble(price, digits);
     }

   int               SpreadPoints(void) const
     {
      return (int)SymbolInfoInteger(m_symbol, SYMBOL_SPREAD);
     }

   double            NormalizeLot(const double lot) const
     {
      double minLot  = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_MIN);
      double maxLot  = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_MAX);
      double step    = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_STEP);
      if(step <= 0.0)
         return lot;

      double normalized = MathFloor(lot / step) * step;
      if(normalized < minLot)
         normalized = minLot;
      if(normalized > maxLot)
         normalized = maxLot;

      const int volumeDigits = (step >= 0.1) ? 1 : 2;
      return NormalizeDouble(normalized, volumeDigits);
     }

   bool              ValidateStops(const ENUM_SIGNAL_DIR direction,
                                   const double entryPrice,
                                   const double sl,
                                   const double tp,
                                   string &rejectReason) const
     {
      rejectReason = "";

      if(entryPrice <= 0.0)
        {
         rejectReason = "Invalid entry price";
         return false;
        }

      const double point      = SymbolInfoDouble(m_symbol, SYMBOL_POINT);
      const int    stopLevel  = StopLevelPoints();
      const int    freezeLevel = FreezeLevelPoints();
      const double minDist    = stopLevel * point;
      const double freezeDist = freezeLevel * point;

      if(direction == SIG_BUY)
        {
         if(sl > 0.0 && (entryPrice - sl) < minDist)
           {
            rejectReason = "Buy SL too close (stops level)";
            return false;
           }
         if(tp > 0.0 && (tp - entryPrice) < minDist)
           {
            rejectReason = "Buy TP too close (stops level)";
            return false;
           }
         if(sl > 0.0 && (entryPrice - sl) < freezeDist)
           {
            rejectReason = "Buy SL inside freeze level";
            return false;
           }
        }
      else if(direction == SIG_SELL)
        {
         if(sl > 0.0 && (sl - entryPrice) < minDist)
           {
            rejectReason = "Sell SL too close (stops level)";
            return false;
           }
         if(tp > 0.0 && (entryPrice - tp) < minDist)
           {
            rejectReason = "Sell TP too close (stops level)";
            return false;
           }
         if(sl > 0.0 && (sl - entryPrice) < freezeDist)
           {
            rejectReason = "Sell SL inside freeze level";
            return false;
           }
        }

      const double minLot = SymbolInfoDouble(m_symbol, SYMBOL_VOLUME_MIN);
      if(minLot <= 0.0)
        {
         rejectReason = "Symbol volume min unavailable";
         return false;
        }

      return true;
     }
  };

#endif
