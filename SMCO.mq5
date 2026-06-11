//+------------------------------------------------------------------+
//|                                                         SMCO.mq5 |
//|                    SMCO Phase 1 — execution engine wiring only |
//+------------------------------------------------------------------+
#property copyright "Copyright 2026"
#property version   "1.00"

#include "config/Inputs.mqh"
#include "core/Types.mqh"
#include "core/SignalEngine.mqh"
#include "core/RiskEngine.mqh"
#include "core/ExecutionEngine.mqh"
#include "core/StateManager.mqh"
#include "utils/Logger.mqh"
#include "utils/SymbolInfo.mqh"

CLogger           g_logger;
CSymbolHelper     g_symbol;
CStateManager     g_state;
CSignalEngine     g_signal;
CRiskEngine       g_risk;
CExecutionEngine  g_execution;

datetime          g_lastBarTime = 0;
bool              g_isNetting   = true;

SignalResult      g_lastSignal;
RiskDecision      g_lastRisk;
TradeRecord       g_lastTrade;

string SignalDirText(const ENUM_SIGNAL_DIR dir)
  {
   if(dir == SIG_BUY)  return "BUY";
   if(dir == SIG_SELL) return "SELL";
   return "NONE";
  }

string AccountModeText(void)
  {
   const long mode = AccountInfoInteger(ACCOUNT_MARGIN_MODE);
   if(mode == ACCOUNT_MARGIN_MODE_RETAIL_NETTING)
      return "netting";
   if(mode == ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
      return "hedging";
   return "unknown";
  }

bool IsNewBar(void)
  {
   const datetime barTime = iTime(_Symbol, PERIOD_CURRENT, 0);
   if(barTime == 0)
      return false;
   if(barTime != g_lastBarTime)
     {
      g_lastBarTime = barTime;
      return true;
     }
   return false;
  }

void UpdateDebugPanel(void)
  {
   if(!InpShowDebugPanel)
     {
      Comment("");
      return;
     }

   string panel = "SMCO Execution Engine\n";
   panel += "Symbol: " + _Symbol + " | TF: " + EnumToString((ENUM_TIMEFRAMES)_Period) + "\n";
   panel += "Account: " + AccountModeText() + " | Magic: " + IntegerToString(InpMagicNumber) + "\n";
   panel += "Signal: " + SignalDirText(g_lastSignal.direction) + " — " + g_lastSignal.reason + "\n";
   panel += "Risk: " + (g_lastRisk.approved ? "GO" : "NO-GO") + " — " + g_lastRisk.rejectReason + "\n";
   panel += "Cooldown: " + (g_state.IsCooldownActive() ? "active" : "clear") + "\n";
   panel += "Loss pause: " + (g_state.IsLossPauseActive() ? "active" : "clear") + "\n";
   panel += "Consec losses: " + IntegerToString(g_state.GetConsecLosses()) + "\n";
   panel += "Last trade: " + (g_lastTrade.success ? "OK" : "FAIL") + " — " + g_lastTrade.message + "\n";
   Comment(panel);
  }

int OnInit()
  {
   g_logger.SetLevel(InpLogLevel);
   g_logger.SetPrefix("SMCO");

   g_symbol.Init(_Symbol, g_logger);

   const long marginMode = AccountInfoInteger(ACCOUNT_MARGIN_MODE);
   g_isNetting = (marginMode == ACCOUNT_MARGIN_MODE_RETAIL_NETTING);

   if(!g_state.Init(InpMagicNumber, g_logger))
      return INIT_FAILED;
   if(!g_signal.Init(InpSignalMode, InpEmaPeriod, g_logger))
      return INIT_FAILED;
   if(!g_risk.Init(InpMagicNumber, g_isNetting, g_state, g_symbol, g_logger))
      return INIT_FAILED;
   if(!g_execution.Init(InpMagicNumber, InpSlippagePoints, InpMaxRetries, g_symbol, g_logger))
      return INIT_FAILED;

   g_lastBarTime = iTime(_Symbol, PERIOD_CURRENT, 0);

   g_logger.Info("SMCO initialized on " + _Symbol +
                 " " + EnumToString((ENUM_TIMEFRAMES)_Period) +
                 " | mode=" + AccountModeText());

   UpdateDebugPanel();
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   g_signal.Shutdown();
   g_risk.Shutdown();
   Comment("");
   g_logger.Info("SMCO stopped, reason=" + IntegerToString(reason));
  }

void OnTick()
  {
   if(!IsNewBar())
      return;

   g_logger.Debug("New bar " + TimeToString(g_lastBarTime, TIME_DATE|TIME_MINUTES));

   g_lastSignal = g_signal.Evaluate();
   g_logger.Debug("Signal: " + SignalDirText(g_lastSignal.direction) + " — " + g_lastSignal.reason);

   g_lastRisk = g_risk.Evaluate(g_lastSignal);
   if(!g_lastRisk.approved)
     {
      g_logger.Info("Risk blocked: " + g_lastRisk.rejectReason);
      UpdateDebugPanel();
      return;
     }

   g_lastTrade = g_execution.Execute(g_lastRisk);
   UpdateDebugPanel();
  }

void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
  {
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD)
      return;

   if(!HistoryDealSelect(trans.deal))
      return;

   if(HistoryDealGetString(trans.deal, DEAL_SYMBOL) != _Symbol)
      return;
   if((int)HistoryDealGetInteger(trans.deal, DEAL_MAGIC) != InpMagicNumber)
      return;

   const long entry = HistoryDealGetInteger(trans.deal, DEAL_ENTRY);
   if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
      return;

   const double profit = HistoryDealGetDouble(trans.deal, DEAL_PROFIT) +
                         HistoryDealGetDouble(trans.deal, DEAL_SWAP) +
                         HistoryDealGetDouble(trans.deal, DEAL_COMMISSION);

   if(profit < 0.0)
     {
      g_state.IncrementConsecLoss();
      if(g_state.GetConsecLosses() >= InpMaxConsecLoss)
         g_state.SetLossPause(InpLossPauseHours);
     }
   else
     {
      g_state.ResetConsecLoss();
     }

   g_state.SetCooldown(InpCooldownMinutes);
   g_logger.Trade("Position closed P/L=" + DoubleToString(profit, 2));
   UpdateDebugPanel();
  }
