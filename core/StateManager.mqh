//+------------------------------------------------------------------+
//|                                                 StateManager.mqh |
//|              SMCO Phase 1 — persistent state via Global Variables |
//+------------------------------------------------------------------+
#ifndef SMCO_STATEMANAGER_MQH
#define SMCO_STATEMANAGER_MQH

#include "../utils/Logger.mqh"

class CStateManager
  {
private:
   int      m_magic;
   CLogger *m_logger;

   string   KeyCooldown(void)    const { return "SMCO_CooldownEnd_"    + IntegerToString(m_magic); }
   string   KeyConsecLoss(void)  const { return "SMCO_ConsecLoss_"     + IntegerToString(m_magic); }
   string   KeyLossPause(void)   const { return "SMCO_LossPauseEnd_"    + IntegerToString(m_magic); }
   string   KeyDayEquity(void)   const { return "SMCO_DayStartEquity_" + IntegerToString(m_magic); }
   string   KeyDayDate(void)     const { return "SMCO_DayStartDate_"   + IntegerToString(m_magic); }

   void     SetGlobalTime(const string key, const datetime value) const
     {
      GlobalVariableSet(key, (double)value);
     }

   datetime GetGlobalTime(const string key) const
     {
      if(!GlobalVariableCheck(key))
         return 0;
      return (datetime)(long)GlobalVariableGet(key);
     }

   void     SetGlobalInt(const string key, const int value) const
     {
      GlobalVariableSet(key, (double)value);
     }

   int      GetGlobalInt(const string key, const int defaultValue = 0) const
     {
      if(!GlobalVariableCheck(key))
         return defaultValue;
      return (int)GlobalVariableGet(key);
     }

   void     SetGlobalDouble(const string key, const double value) const
     {
      GlobalVariableSet(key, value);
     }

   double   GetGlobalDouble(const string key, const double defaultValue = 0.0) const
     {
      if(!GlobalVariableCheck(key))
         return defaultValue;
      return GlobalVariableGet(key);
     }

public:
                     CStateManager(void) : m_magic(0), m_logger(NULL) {}

   bool              Init(const int magic, CLogger &logger)
     {
      m_magic  = magic;
      m_logger = GetPointer(logger);
      EnsureDayStart();
      if(m_logger != NULL)
         m_logger.Debug("State restored — consec loss: " + IntegerToString(GetConsecLosses()) +
                        ", cooldown: " + (IsCooldownActive() ? "active" : "clear"));
      return true;
     }

   void              EnsureDayStart(void)
     {
      const datetime today = StringToTime(TimeToString(TimeCurrent(), TIME_DATE));
      const datetime storedDate = (datetime)(long)GetGlobalDouble(KeyDayDate(), 0.0);

      if(storedDate != today)
        {
         SetGlobalDouble(KeyDayDate(), (double)today);
         SetGlobalDouble(KeyDayEquity(), AccountInfoDouble(ACCOUNT_EQUITY));
         if(m_logger != NULL)
            m_logger.Info("Day-start equity reset: " + DoubleToString(GetDayStartEquity(), 2));
        }
      else if(!GlobalVariableCheck(KeyDayEquity()))
        {
         SetGlobalDouble(KeyDayEquity(), AccountInfoDouble(ACCOUNT_EQUITY));
        }
     }

   double            GetDayStartEquity(void) const
     {
      return GetGlobalDouble(KeyDayEquity(), AccountInfoDouble(ACCOUNT_EQUITY));
     }

   bool              IsDailyLossBreached(const double maxLossPct) const
     {
      const double dayStart = GetDayStartEquity();
      if(dayStart <= 0.0)
         return false;
      const double equity = AccountInfoDouble(ACCOUNT_EQUITY);
      const double lossPct = (dayStart - equity) / dayStart * 100.0;
      return (lossPct >= maxLossPct);
     }

   bool              IsCooldownActive(void) const
     {
      const datetime endTime = GetGlobalTime(KeyCooldown());
      return (endTime > 0 && TimeCurrent() < endTime);
     }

   datetime          CooldownEndTime(void) const
     {
      return GetGlobalTime(KeyCooldown());
     }

   void              SetCooldown(const int minutes)
     {
      if(minutes <= 0)
         return;
      const datetime endTime = TimeCurrent() + minutes * 60;
      SetGlobalTime(KeyCooldown(), endTime);
      if(m_logger != NULL)
         m_logger.Debug("Cooldown set until " + TimeToString(endTime, TIME_DATE|TIME_MINUTES));
     }

   int               GetConsecLosses(void) const
     {
      return GetGlobalInt(KeyConsecLoss(), 0);
     }

   void              IncrementConsecLoss(void)
     {
      const int count = GetConsecLosses() + 1;
      SetGlobalInt(KeyConsecLoss(), count);
      if(m_logger != NULL)
         m_logger.Info("Consecutive losses: " + IntegerToString(count));
     }

   void              ResetConsecLoss(void)
     {
      SetGlobalInt(KeyConsecLoss(), 0);
      if(m_logger != NULL)
         m_logger.Debug("Consecutive loss counter reset");
     }

   bool              IsLossPauseActive(void) const
     {
      const datetime endTime = GetGlobalTime(KeyLossPause());
      return (endTime > 0 && TimeCurrent() < endTime);
     }

   datetime          LossPauseEndTime(void) const
     {
      return GetGlobalTime(KeyLossPause());
     }

   void              SetLossPause(const int hours)
     {
      if(hours <= 0)
         return;
      const datetime endTime = TimeCurrent() + hours * 3600;
      SetGlobalTime(KeyLossPause(), endTime);
      if(m_logger != NULL)
         m_logger.Info("Loss pause active until " + TimeToString(endTime, TIME_DATE|TIME_MINUTES));
     }
  };

#endif
