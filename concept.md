We are building an MT5 Expert Advisor (EA) centred around the following trading concept and system architecture:
[Foundational Framework Before Strategies
Before covering individual strategies, these principles apply universally to every system in this report.
Capital constraints shape everything. At $100–$200, you are operating micro lots (0.01). One micro lot on EURUSD is roughly $0.10 per pip. A 10-pip stop costs $1, which is 0.5–1% of your capital. This is actually a strength — you can apply textbook risk management from day one without needing large capital.
Spread is your biggest hidden enemy on 1m. A 1.5-pip average spread on a 5-pip scalp target means spread alone is 30% of your potential gain before commissions. You must use ECN/raw spread brokers (IC Markets, Pepperstone, Blueberry Markets). Standard accounts with 2–3 pip spreads make most 1m strategies mathematically negative expectancy before they even begin.
Session filtering is non-negotiable. The 1-minute chart produces signals 24 hours a day. The majority of those signals outside of active market hours are noise. Every EA in this report must include a hard session gate: London open 07:00–12:00 GMT and NY overlap 13:00–17:00 GMT. Asian session trading on 1m with any of these strategies is not recommended for a starting system.
Multi-timeframe logic should cascade top-down. The EA checks D1 for directional bias, H4 for structural alignment, H1 or 15m for zone confirmation, then drops to 1m only for the trigger. No signal fires without the higher timeframes agreeing. This single rule eliminates a large percentage of false entries.
Risk per trade: Use ATR-based stop sizing and back-calculate lot size from the ATR stop distance. Never fix lot size; always derive it from the stop.
Daily loss circuit breaker: 5%. When the account loses 5% in a single day, the EA closes all open trades and stops placing new ones until the next session. This prevents the account from being destroyed by a single bad day or news event.
Consecutive loss pause. After three consecutive losses, the EA halts for two hours. This prevents runaway losses during broken market conditions that temporarily invalidate the strategy's edge.Strategy 4: Smart Money Concepts — Order Block and Break of Structure
Overview
This strategy is based on Smart Money Concepts, a methodology that attempts to model institutional order flow by identifying where large participants have placed and are likely to defend significant positions. It produces fewer trades than the other strategies but with higher quality setups and better risk-to-reward ratios. It is more complex to code than the previous three strategies.
Theoretical Edge
Large institutions cannot fill their full position in a single order without significantly moving the market. Instead, they spread entries across multiple price touches at specific zones. These zones, called order blocks, are identifiable as the last bearish candle before a strong bullish impulse (a bullish order block) or the last bullish candle before a strong bearish impulse (a bearish order block). The theory holds that unfilled portions of the institutional order remain at these zones, and when price returns to them, the institution defends them with additional buying or selling.
A Break of Structure (BOS) is the signal that institutional intent has shifted. When price creates a new higher high in a previously ranging or bearish market, it has broken structure to the upside. This indicates that buyers have overcome sellers. The next logical trade is to wait for price to return to the last bullish order block — the institutional cost basis — and enter long with a stop below that block.
The edge is precisely that: you are entering at the same price the institution entered, with stops just below their likely defensive zone. If they defend it, the trade works. If they abandon it, you exit with a defined loss at a level that also invalidates the institutional thesis.
Indicators and Structures Used
This strategy is primarily structure-based rather than indicator-based. The key structures identified algorithmically are the Break of Structure — a close above the previous swing high (bullish BOS) or below the previous swing low (bearish BOS); the Order Block — the last opposite-directional candle before the BOS impulse; and the Fair Value Gap (FVG) — a three-candle imbalance where the middle candle's range does not overlap with either the preceding or following candle's wick, representing a gap in two-way price delivery.
Supporting indicators include the 200 EMA on the 15-minute chart for trend alignment, the ATR(14) for stop sizing, and optionally a session killzone filter (the optimal trade entry windows of 02:00–05:00 GMT and 08:00–11:00 GMT on major forex pairs).
Entry Conditions
On the 4-hour chart, identify a recent BOS in either direction. This establishes the directional bias. On the 1-hour chart, identify the order block that preceded the impulse which caused the BOS. Note the high and low of that order block candle.
On the 1-minute chart, wait for price to return into the order block zone. Within the zone, look for one of the following confirmation signals: a bullish or bearish engulfing candle, a pin bar rejecting from the zone, or a Fair Value Gap that is now being mitigated (price returning to fill the imbalance and then resuming direction).
Enter on the next candle open after the confirmation signal appears within the order block zone.
Stop Loss and Take Profit
The stop loss is placed below the low of the bullish order block (for longs) or above the high of the bearish order block (for shorts). This is a structurally logical stop — if the order block is invalidated by a full candle close through it, the institutional thesis is void.
The take profit is set at the next significant liquidity zone — the most recent swing high (for longs) or swing low (for shorts) that has not been taken out. This represents the next pool of resting limit orders or stop losses that institutional players are targeting. Risk-to-reward ratios on these setups frequently reach 3:1 to 5:1 because the stop is tight (at the zone boundary) and the target is a full structural move away.
Trade Frequency
This is a low-frequency strategy by design. Expect 3 to 10 qualified setups per day across multiple pairs and sessions. The low frequency is a feature, not a bug, for small accounts — it minimizes commission drag and forces selectivity.
Strengths
This strategy has the best average RR of any system in this report. When correctly identified and coded, the order block and BOS framework aligns entries with institutional intent, which means the market is working with your trade rather than against it. The low frequency combined with high RR means a 50% win rate is still profitable. Winning trades run significantly further than losing trades are cut.
Weaknesses
This is the hardest strategy in this report to code correctly. Identifying BOS, order blocks, and FVGs algorithmically requires robust swing point detection, which is sensitive to parameter choices. The definition of what constitutes a valid order block versus a random candle is inherently subjective when translated into code. Over-optimization is a real risk — the backtested parameters may not hold forward.
Additionally, the strategy requires more chart reading skill to validate during development. It is not recommended as a first build. Develop and prove Strategies 1 or 6 first, then layer this in as an additional strategy module.
Recommended Pairs
EURUSD, GBPUSD, XAUUSD. Gold in particular tends to respect order blocks very cleanly due to the concentration of institutional participants. Indices (US30, NAS100) are also strong candidates for this approach during NY session.
]
Current Development Scope (Phase 1):
The focus right now is strictly on building the automated execution engine based on the selected indicators and signal logic. We are intentionally keeping the system lightweight and modular at this stage.
Important:
Do NOT introduce advanced filtering, AI layers, session filters, portfolio management, adaptive optimisation, or overengineered logic yet.
Do NOT add unnecessary complexity outside the core execution workflow.
The goal is simply to automate trade execution reliably using the selected indicators and trading conditions.
Core Objective:
Build a configurable execution engine capable of:
Reading indicator values and market conditions in real time
Evaluating entry conditions
Executing buy/sell trades automatically
Managing basic trade risk
Providing clean parameter configuration for optimization and future scaling
Execution Engine Requirements:
Configurable indicator inputs
Configurable entry conditions
Buy/sell execution logic
Support for market orders initially
Clean order validation before execution
Low-latency and lightweight processing
Modular architecture for future expansion
Basic Risk Management & Position Sizing:
Include foundational risk and trade management features only, such as the following:
Fixed lot size input
Optional risk-based position sizing (% (risk per trade)
Stop Loss (fixed points/pips or ATR-based if applicable)
Take Profit configuration
Risk-to-reward ratio support
Maximum spread filter
Slippage control
Maximum simultaneous open trades
Basic cooldown between trades
Magic number management
Equity/balance safety checks
Configurable trading permissions (buy only / sell only / both)
One Symbol vs Multi-Symbol
Use:
Single symbol
Single timeframe
Based strictly on the current chart
This is the correct decision for Phase 1.
Benefits:
Simpler execution flow
Easier debugging
Lower CPU usage
Cleaner state management
More reliable order tracking
Avoids synchronization complexity
Architecture assumption:
One EA instance per chart
One symbol context
One timeframe context
Avoid for now:
multi-symbol scanning
centralized portfolio engine
cross-chart communication
symbol routing
correlation logic
Future extensibility:
Your modular structure should still isolate the following:
signal engine
execution engine
risk engine
This makes future multi-symbol expansion possible without rewriting the core.
The EA should:
Be modular and extensible
Use clean separation of concerns
Support future integration of:
filters
session logic
AI optimization
volatility layers
portfolio controls
advanced trade management
multi-strategy routing
Architecture Goals:
Clean and maintainable codebase
Production-style folder structure
Clear module responsibilities
Configurable engine design
Scalable architecture without premature complexity
High execution reliability
Easy debugging and testing
Suggested Focus Areas:
Signal evaluation pipeline
Indicator management system
Trade execution module
Risk management module
Position sizing engine
Configuration/input management
Logging and debugging utilities
State and trade tracking
What I need from you:
Design the execution engine architecture
Define module responsibilities and execution workflow
Recommend an MT5 production-grade folder structure
Suggest industry best practices for EA development
Keep implementation practical, scalable, and efficient
Avoid unnecessary abstraction or feature creep
Prioritize configurability, maintainability, and execution reliability
The current objective is NOT strategy perfection or advanced intelligence.
The objective is building a strong, configurable execution foundation first.


Gap answered
Here are my recommendations for each gap:

**Phase 1 Signal Definition**
- Use a placeholder signal module that fires on a simple condition (e.g., price crosses 200 EMA on chart TF)
- Label it clearly as `SIGNAL_PLACEHOLDER` so it's swapped out, not refactored later
- Full SMC logic is Phase 2; don't partially implement it now

**Multi-TF Policy**
- Stay strictly on chart TF in Phase 1
- No `iClose(_Symbol, PERIOD_H4, …)` calls yet
- Reserve multi-TF reads for Phase 2 signal module; the engine shouldn't care what TF signals come from

**Module Interfaces**
- Signal owns: direction, strength/confidence flag, suggested SL/TP levels (optional hint)
- Risk owns: final SL/TP in points, lot size, go/no-go decision
- Execution owns: order construction, submission, retry, and tracking
- Use structs: `SignalResult`, `RiskDecision`, `OrderRequest`, `TradeRecord`

**Folder Structure**
```
SMCEA/
├── SMCEA.mq5
├── core/
│   ├── SignalEngine.mqh
│   ├── RiskEngine.mqh
│   ├── ExecutionEngine.mqh
│   └── StateManager.mqh
├── config/
│   └── Inputs.mqh
├── utils/
│   ├── Logger.mqh
│   └── SymbolInfo.mqh
└── SMCEA.mqproj
```
- Register every `.mqh` in `.mqproj` manually or they won't compile on fresh clone

**Execution Timing**
- New bar only for Phase 1 — simpler state, no tick spam, easier to debug
- Enter on next candle open after signal bar closes
- Revisit tick-level entry in Phase 2 for precision

**Order Failure Handling**
- Retry up to 3 times with a 200ms delay on requotes/off-quotes
- Log `GetLastError()` code on every failure
- Hard-reject and skip the bar on invalid stops or freeze level violations
- No silent failures — every rejection writes to log

**Account Mode**
- Detect netting vs hedging via `AccountInfoInteger(ACCOUNT_MARGIN_MODE)` at `OnInit`
- In netting mode, check existing position direction before sending — no opposing trades
- In hedging mode, track by magic number only
- Phase 1: support netting first; hedging support is a flag to enable later

**Stop Level Validation**
- Pull `SYMBOL_TRADE_STOPS_LEVEL` and `SYMBOL_TRADE_FREEZE_LEVEL` on every order
- Normalize all prices to `_Digits` using `NormalizeDouble`
- Add a utility function `ValidateStops()` called before every `OrderRequest` is built — this lives in `SymbolInfo.mqh`

**State Persistence**
- Use MT5 Global Variables for cooldown timer and consecutive loss counter
- Name them with magic number suffix: `SMCEA_LastLoss_<magic>`, `SMCEA_CooldownEnd_<magic>`
- On `OnInit`, read and restore state; on `OnDeinit`, leave them (they survive restart by design)

**Universal Risk Rules (Phase 1 scope)**
- Daily 5% breaker: **IN** — it's one equity check, low complexity, high protection value
- 3-loss consecutive pause: **IN** — already need loss counter for state; trivial to add the halt condition
- Both belong in `RiskEngine.mqh`; they're not advanced features, they're safety rails

**ATR vs Fixed SL**
- Default to ATR(14)-based SL for first working build
- Fixed pip SL as fallback input if ATR returns zero or symbol has no history
- Mode selected via enum input: `SL_MODE_ATR` / `SL_MODE_FIXED`

**SMC Algorithm Spec (Phase 2 backlog)**
- Swing lookback: configurable input, default 10 bars
- BOS: close-based only (not wick) — more conservative, fewer false breaks
- OB displacement threshold: minimum 3× ATR move off the OB candle to qualify
- OB invalidation: full candle close through the OB body (not just wick)
- FVG: classic three-candle definition, mitigation = price trades into the gap ≥50%
- Liquidity target: most recent unmitigated swing high/low within 200 bars

**Logging Levels**
- Three levels: `LOG_DEBUG`, `LOG_INFO`, `LOG_TRADE`
- Default to `LOG_TRADE` in production, `LOG_DEBUG` during build
- On-chart comment showing last signal, last trade result, cooldown status — toggle via input bool `ShowDebugPanel`

**Input Surface**
```
// --- Signal ---
enum ENUM_SIGNAL_MODE { SIGNAL_PLACEHOLDER, SIGNAL_SMC };

// --- Risk ---
enum ENUM_SL_MODE { SL_ATR, SL_FIXED };
enum ENUM_SIZE_MODE { SIZE_FIXED_LOT, SIZE_RISK_PCT };
enum ENUM_TRADE_DIR { DIR_BOTH, DIR_BUY_ONLY, DIR_SELL_ONLY };

// --- Execution ---
int    MagicNumber
int    MaxSpreadPoints
int    SlippagePoints
int    MaxOpenTrades
int    CooldownMinutes
int    MaxRetries

// --- Debug ---
bool   ShowDebugPanel
ENUM_LOG_LEVEL LogLevel
```
- Group inputs with `// --- Section ---` headers for MT5 input panel readability