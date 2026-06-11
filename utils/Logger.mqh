//+------------------------------------------------------------------+
//|                                                       Logger.mqh |
//|                              SMCO Phase 1 — logging utility      |
//+------------------------------------------------------------------+
#ifndef SMCO_LOGGER_MQH
#define SMCO_LOGGER_MQH

#include "../core/Types.mqh"

class CLogger
  {
private:
   ENUM_LOG_LEVEL m_level;
   string         m_prefix;

public:
                     CLogger(void) : m_level(LOG_TRADE), m_prefix("SMCO") {}

   void              SetLevel(const ENUM_LOG_LEVEL level) { m_level = level; }
   void              SetPrefix(const string prefix)     { m_prefix = prefix; }

   void              Debug(const string message) const
     {
      if(m_level <= LOG_DEBUG)
         Print(m_prefix, " [DEBUG] ", message);
     }

   void              Info(const string message) const
     {
      if(m_level <= LOG_INFO)
         Print(m_prefix, " [INFO] ", message);
     }

   void              Trade(const string message) const
     {
      if(m_level <= LOG_TRADE)
         Print(m_prefix, " [TRADE] ", message);
     }

   void              Error(const string message, const int errorCode = 0) const
     {
      if(errorCode != 0)
         Print(m_prefix, " [ERROR] ", message, " (", errorCode, ")");
      else
         Print(m_prefix, " [ERROR] ", message);
     }
  };

#endif
