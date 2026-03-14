//+------------------------------------------------------------------+
//|           BNF_TITANFx_Unified v2.9  (REV CONFIRM FIX)            |
//+------------------------------------------------------------------+
#property version   "2.9"
#property strict

#include <Trade/Trade.mqh>
#include <Trade/PositionInfo.mqh>

CTrade        trade;
CPositionInfo posInfo;

//============================================================
// INPUT
//============================================================
input group "=== SIMBOLI & REFRESH ==="
input string  SymbolsList =
"EURUSD,GBPUSD,USDJPY,USDCHF,AUDUSD,NZDUSD,USDCAD,"
"EURGBP,EURJPY,GBPJPY,EURCHF,AUDJPY,GBPCHF,EURAUD,EURCAD,"
"GOLD,Usa500,UsaTec,Ger40";
input int             RefreshSeconds  = 3;
input ENUM_TIMEFRAMES CalcTF          = PERIOD_H1;

input group "=== BNF MEAN REVERSION ==="
input int    MA_Period       = 25;
input double DropThreshold   = 0.5;
input double DropMaxPct      = 8.0;
input int    LookbackBars    = 10;
input int    BNF_RSI_Period  = 14;
input double BNF_RSI_OB      = 58.0;
input double BNF_RSI_OS      = 42.0;
input int    SR_Lookback     = 20;
input double SupportBreakPct = 0.2;
input double RecoveryMinPct  = 0.05;

input group "=== BNF PRICE ACTION ==="
input bool   PA_Enable            = true;
input int    PA_MinScoreForForte  = 20;
input double PinBarRatio          = 2.0;
input double EngulfingMinSize     = 1.2;
input int    PA_StructureLookback = 5;
input int    PA_VolumePeriods     = 20;

input group "=== Z-SCORE ==="
input bool   ZScore_Enable        = true;
input int    ZScore_Period        = 25;
input double ZScore_OS            = -0.6;
input double ZScore_OB            = 0.6;
input double ZScore_DoubleReq     = 2.0;
input bool   ZScore_FilterSignals = false;

input group "=== TITANFX ENGINE ==="
input ENUM_TIMEFRAMES TitanTF      = PERIOD_H4;
input int    Titan_RSI_Period      = 14;
input int    Titan_RSI_OB          = 70;
input int    Titan_RSI_OS          = 30;
input int    Titan_MACD_Fast       = 12;
input int    Titan_MACD_Slow       = 26;
input int    Titan_MACD_Signal     = 9;
input bool   Titan_CloseOnMACDZero = true;
input int    Titan_MaxMACDWaitBars = 10;

input group "=== TITANFX AGENT ==="
input bool   AgentEnabled        = true;
input int    AgentMinScore       = 65;
input double AI_MinConfidence    = 75.0;

input group "=== BREAKOUT MONITOR ==="
input int    BM_VolumePeriod      = 20;
input double BM_VolumeMultiplier  = 1.2;
input int    BM_MomentumPeriod    = 5;
input double BM_MinMomentumPips   = 1.5;
input double BM_MinVolatilityPips = 2.0;
input double BM_VolExplosionMult  = 1.8;
input double BM_MinVolForDouble   = 8.0;
input int    BM_SRLookback        = 50;
input double BM_SRProximityPct    = 0.5;
input bool   EnableAutoTPSL       = true;
input int    ATRPeriod            = 20;
input double TPMultiplier         = 1.5;
input double SLMultiplier         = 1.0;
input bool   BM_ShowDetail        = true;

input group "=== CONFLUENZA / REVERSAL ==="
input double Conf_FullScore       = 55.0;
input double Conf_HalfScore       = 35.0;
input int    Conf_MinBMScore      = 3;
input bool   Req3                 = true;
input int    Rev_MinBMSetup       = 4;   // da qui può iniziare il setup
input int    Rev_MinBMConfirm     = 5;   // da qui può diventare ingresso reale
input int    Rev_LookbackOppCandle= 4;

input group "=== TRADING ==="
input bool   AutoExecutor_Enable = false;
input double Risk_Percent        = 1.0;
input double RR_Multiplier       = 2.0;
input int    MaxOpenTrades       = 3;
input double Inp_LotSize         = 0.01;
input long   Inp_Magic           = 789123;
input int    Inp_Slippage        = 80;
input bool   Inp_AutoAdjustVol   = true;
input int    Inp_TP_Points       = 0;
input int    Inp_SL_Points       = 0;

input group "=== UI & NOTIFICHE ==="
input bool   OpenNewChart        = true;
input ENUM_TIMEFRAMES BtnTF      = PERIOD_H1;
input bool   EnableNotifications = true;
input int    AlertCooldown       = 15;
input int    PriceScaleWidth     = 10;

input group "=== AUTO RESET ==="
input bool   AutoResetEnable     = true;
input int    AutoResetHour       = 6;
input bool   ResetUseLocalTime   = true;

input group "=== COLORI ==="
input color  ColBG               = C'10,12,22';
input color  ColHeader           = C'25,28,45';
input color  ColRowEven          = C'18,21,33';
input color  ColRowOdd           = C'22,25,38';

//============================================================
// STRUTTURE
//============================================================
struct SData
{
   string sym, real;
   double bnfMA, bnfPrice, bnfDropPct, bnfRSI, bnfATR;
   double bnfSupportLevel, bnfResistLevel;
   double bnfZScore;
   bool   bnfZLong, bnfZShort;
   bool   bnfMeanRevLong, bnfSupportLong, bnfMeanRevShort, bnfResistShort;
   int    bnfPAScore;
   string bnfState;

   double tScore, tRSI, tEMA200;
   string tDir, tReg, tStr, tEntry;

   int    agPending;
   string agText;
   double agReliab;
   int    agWaitCount;
   datetime agLastBarTime, agLastCloseBar;
   bool   agPendingPushed;
   datetime agNextAllowed;
   int    agFlash;

   int    bmScore;
   bool   bmVolOK, bmVolatOK, bmMomOK, bmPatOK, bmStrOK, bmSROK, bmZOK;
   string bmTrend;
   double bmEntryHigh, bmEntryLow;
   bool   bmTPSLSet;

   bool   revSetupLong;
   bool   revSetupShort;
   bool   revConfirmLong;
   bool   revConfirmShort;
   int    revRefShift;
   double revRefHigh;
   double revRefLow;

   string opDir;   // direzione operativa pannello
   string cDir;
   string cSig;
   color  cCol;
   datetime lastAlert;
};

struct SHandles
{
   int bnf_ma, bnf_rsi, bnf_atr;
   int t_rsi, t_macd, t_atr_h1, t_atr_h4, t_ema200;
};

SData     D[];
SHandles  H[];
string    Syms[];
int       N;

bool   gAutoEnabled  = true;
bool   gAgentEnabled = true;
int    gLastYMD      = -1;
bool   gTPSLAlreadySet[];
bool   gPanelBuilt   = false;
int    gLastPW       = 0;
int    gLastPH       = 0;

const string PFX = "UFX_";
int PW, PH;
const int NC = 11;
int CW[11];
const int CG = 5;
const int RH=26, HDR=28, TTL=75, CTR=36, PM=6;

int BlockW()
{
   int w=0;
   for(int i=0;i<NC;i++) w+=CW[i];
   return w + CG*(NC-1) + 4;
}

void CalcCW()
{
   int chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int available = (chartW - PriceScaleWidth - PM*2 - 8) / 2;
   int gaps = CG*(NC-1) + 4;
   int total = available - gaps;
   int prop[11] = {72, 82, 44, 42, 46, 44, 44, 68, 44, 84, 42};
   int propSum  = 612;

   for(int i=0;i<11;i++)
      CW[i] = MathMax(28, (int)MathRound((double)prop[i] / propSum * total));
}

//============================================================
// PROTOTIPI
//============================================================
void InitHandles(int i);
void FreeHandles(int i);
void CalcBNF(int idx);
int  CalcPA(int idx, const string sym, bool blo, bool abo);
void CalcTitan(int idx);
void RunAgentLogic();
void ManageMACDClose();
void CalcBM(int idx);
void SetBMTPSL(int idx);
bool CheckBMDouble(int idx);
double PipVal(const string sym);
void CalcConf(int idx);
void CalcReversalConfirm(int idx);
int  FindLastOppositeCandleShift(const string sym, ENUM_TIMEFRAMES tf, bool forLong, int maxLookback);
bool OpenTrade(const string sym, ENUM_ORDER_TYPE type, int idx);
bool HasPosition(const string sym);
double CalculateRiskLot(const string sym, const string dir);
void RecalcSize();
void BuildPanel();
void RefreshPanel();
double CalcTop5Score(int i);
string BmDetailStr(int i);
void UpdateHdrBtns();
void SetL(string n,string t,color c);
void UpdB(string n,string t,color bg);
void DoReset();
void CheckAutoReset();
bool EnsureReady(const string sym);
string ResolveSymbol(const string d);
void ApplyDark(const long id);
void MkR(string n,int x,int y,int w,int h,color bg,color bd);
void MkL(string n,string t,int x,int y,color c,int sz,bool b);
void MkB(string n,string t,int x,int y,int w,int h,color bg);

//============================================================
// INIT / DEINIT
//============================================================
int OnInit()
{
   N = StringSplit(SymbolsList, ',', Syms);
   ArrayResize(D, N);
   ArrayResize(H, N);
   ArrayResize(gTPSLAlreadySet, N);

   for(int i=0; i<N; i++)
   {
      D[i].sym = Syms[i];
      D[i].real = ResolveSymbol(Syms[i]);
      D[i].bnfState = "ATTESA";
      D[i].cSig = "NO";
      D[i].cDir = "NEUTRO";
      D[i].opDir = "WAIT";
      D[i].cCol = clrDimGray;

      D[i].agPending = 0;
      D[i].agText = "---";
      D[i].agReliab = 50.0;
      D[i].agWaitCount = 0;
      D[i].agLastBarTime = 0;
      D[i].agLastCloseBar = 0;
      D[i].agPendingPushed = false;
      D[i].agNextAllowed = 0;
      D[i].agFlash = 0;

      D[i].bmScore = 0;
      D[i].bmTrend = "NEUTRALE";
      D[i].bmEntryHigh = 0;
      D[i].bmEntryLow = 0;
      D[i].bmTPSLSet = false;

      D[i].revSetupLong = false;
      D[i].revSetupShort = false;
      D[i].revConfirmLong = false;
      D[i].revConfirmShort = false;
      D[i].revRefShift = -1;
      D[i].revRefHigh = 0;
      D[i].revRefLow = 0;

      D[i].lastAlert = 0;
      gTPSLAlreadySet[i] = false;

      InitHandles(i);
   }

   ApplyDark(0);
   ChartSetInteger(0, CHART_SHOW_PRICE_SCALE, false);
   ChartSetInteger(0, CHART_SHOW_DATE_SCALE, false);
   ChartRedraw(0);
   Sleep(200);

   RecalcSize();
   BuildPanel();
   EventSetTimer(RefreshSeconds);

   Print("BNF_TITANFx_Unified v2.9 avviato | Simboli:", N,
         " | Agent:", AgentEnabled?"ON":"OFF",
         " | AutoExec:", AutoExecutor_Enable?"ON":"OFF");

   return INIT_SUCCEEDED;
}

void OnDeinit(const int r)
{
   EventKillTimer();

   for(int i=0; i<N; i++)
      FreeHandles(i);

   ObjectsDeleteAll(0, PFX);
   ChartSetInteger(0, CHART_SHOW_PRICE_SCALE, true);
   ChartSetInteger(0, CHART_SHOW_DATE_SCALE, true);
   ChartRedraw(0);
}

void OnTick(){}

void OnTimer()
{
   CheckAutoReset();

   for(int i=0; i<N; i++)
   {
      CalcBNF(i);
      CalcTitan(i);
      CalcBM(i);
      CalcReversalConfirm(i);
      CalcConf(i);
   }

   RunAgentLogic();

   if(Titan_CloseOnMACDZero && gAutoEnabled)
      ManageMACDClose();

   if(AutoExecutor_Enable && gAutoEnabled)
      RunAutoExecutor();

   RefreshPanel();
   ChartRedraw(0);
}

void OnChartEvent(const int id, const long &l, const double &d, const string &s)
{
   if(id == CHARTEVENT_CHART_CHANGE)
   {
      ChartSetInteger(0, CHART_SHOW_PRICE_SCALE, false);
      ChartSetInteger(0, CHART_SHOW_DATE_SCALE, false);

      int nw=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
      int nh=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);

      if(!gPanelBuilt || MathAbs(nw-gLastPW)>10 || MathAbs(nh-gLastPH)>10)
      {
         RecalcSize();
         BuildPanel();
      }
      return;
   }

   if(id != CHARTEVENT_OBJECT_CLICK) return;

   ObjectSetInteger(0, s, OBJPROP_STATE, false);

   if(StringFind(s, PFX+"BTN_") == 0)
   {
      int idx = (int)StringToInteger(StringSubstr(s, StringLen(PFX+"BTN_")));
      if(idx >= 0 && idx < N)
      {
         SymbolSelect(D[idx].real, true);
         if(OpenNewChart)
         {
            long c = ChartOpen(D[idx].real, BtnTF);
            if(c>0) ApplyDark(c);
         }
         else
            ChartSetSymbolPeriod(0, D[idx].real, BtnTF);
      }
   }

   if(s == PFX+"AUTO")  { gAutoEnabled  = !gAutoEnabled;  UpdateHdrBtns(); }
   if(s == PFX+"AGENT") { gAgentEnabled = !gAgentEnabled; UpdateHdrBtns(); }
   if(s == PFX+"RST")   { DoReset(); }
}

//============================================================
// HANDLES
//============================================================
void InitHandles(int i)
{
   string sym = D[i].real;

   H[i].bnf_ma   = INVALID_HANDLE;
   H[i].bnf_rsi  = INVALID_HANDLE;
   H[i].bnf_atr  = INVALID_HANDLE;
   H[i].t_rsi    = INVALID_HANDLE;
   H[i].t_macd   = INVALID_HANDLE;
   H[i].t_atr_h1 = INVALID_HANDLE;
   H[i].t_atr_h4 = INVALID_HANDLE;
   H[i].t_ema200 = INVALID_HANDLE;

   if(!EnsureReady(sym)) return;

   H[i].bnf_ma    = iMA  (sym, CalcTF,  MA_Period, 0, MODE_SMA, PRICE_CLOSE);
   H[i].bnf_rsi   = iRSI (sym, CalcTF,  BNF_RSI_Period, PRICE_CLOSE);
   H[i].bnf_atr   = iATR (sym, CalcTF,  14);

   H[i].t_rsi     = iRSI (sym, TitanTF, Titan_RSI_Period, PRICE_CLOSE);
   H[i].t_macd    = iMACD(sym, TitanTF, Titan_MACD_Fast, Titan_MACD_Slow, Titan_MACD_Signal, PRICE_CLOSE);
   H[i].t_atr_h1  = iATR (sym, PERIOD_H1, 14);
   H[i].t_atr_h4  = iATR (sym, PERIOD_H4, 14);
   H[i].t_ema200  = iMA  (sym, PERIOD_H4, 200, 0, MODE_EMA, PRICE_CLOSE);
}

void FreeHandles(int i)
{
   if(H[i].bnf_ma    !=INVALID_HANDLE){ IndicatorRelease(H[i].bnf_ma);    H[i].bnf_ma    =INVALID_HANDLE; }
   if(H[i].bnf_rsi   !=INVALID_HANDLE){ IndicatorRelease(H[i].bnf_rsi);   H[i].bnf_rsi   =INVALID_HANDLE; }
   if(H[i].bnf_atr   !=INVALID_HANDLE){ IndicatorRelease(H[i].bnf_atr);   H[i].bnf_atr   =INVALID_HANDLE; }
   if(H[i].t_rsi     !=INVALID_HANDLE){ IndicatorRelease(H[i].t_rsi);     H[i].t_rsi     =INVALID_HANDLE; }
   if(H[i].t_macd    !=INVALID_HANDLE){ IndicatorRelease(H[i].t_macd);    H[i].t_macd    =INVALID_HANDLE; }
   if(H[i].t_atr_h1  !=INVALID_HANDLE){ IndicatorRelease(H[i].t_atr_h1);  H[i].t_atr_h1  =INVALID_HANDLE; }
   if(H[i].t_atr_h4  !=INVALID_HANDLE){ IndicatorRelease(H[i].t_atr_h4);  H[i].t_atr_h4  =INVALID_HANDLE; }
   if(H[i].t_ema200  !=INVALID_HANDLE){ IndicatorRelease(H[i].t_ema200);  H[i].t_ema200  =INVALID_HANDLE; }
}

//============================================================
// BNF MEAN REVERSION
//============================================================
void CalcBNF(int idx)
{
   string sym = D[idx].real;

   D[idx].bnfState = "ATTESA";
   D[idx].bnfZScore = 0;
   D[idx].bnfZLong = false;
   D[idx].bnfZShort = false;
   D[idx].bnfMeanRevLong = false;
   D[idx].bnfSupportLong = false;
   D[idx].bnfMeanRevShort = false;
   D[idx].bnfResistShort = false;
   D[idx].bnfPAScore = 0;

   if(H[idx].bnf_ma == INVALID_HANDLE)
   {
      InitHandles(idx);
      if(H[idx].bnf_ma == INVALID_HANDLE) return;
   }

   double maBuf[], rsiBuf[], atrBuf[];
   ArraySetAsSeries(maBuf,true);
   ArraySetAsSeries(rsiBuf,true);
   ArraySetAsSeries(atrBuf,true);

   int need = MathMax(LookbackBars+5, ZScore_Period+5);

   if(CopyBuffer(H[idx].bnf_ma,  0, 0, need, maBuf)  < need) return;
   if(CopyBuffer(H[idx].bnf_rsi, 0, 0, 3,    rsiBuf) < 2)    return;
   if(CopyBuffer(H[idx].bnf_atr, 0, 0, 3,    atrBuf) < 2)    return;

   D[idx].bnfMA    = maBuf[0];
   D[idx].bnfRSI   = rsiBuf[0];
   D[idx].bnfATR   = atrBuf[0];
   D[idx].bnfPrice = SymbolInfoDouble(sym, SYMBOL_BID);

   if(D[idx].bnfPrice <= 0 || D[idx].bnfMA <= 0 || D[idx].bnfATR <= 0) return;

   D[idx].bnfDropPct = ((D[idx].bnfPrice - D[idx].bnfMA) / D[idx].bnfMA) * 100.0;

   bool belowMA = (D[idx].bnfPrice < D[idx].bnfMA);
   bool aboveMA = (D[idx].bnfPrice > D[idx].bnfMA);
   double atr = D[idx].bnfATR;

   if(ZScore_Enable)
   {
      double cl[];
      ArraySetAsSeries(cl,true);

      if(CopyClose(sym, CalcTF, 0, ZScore_Period, cl) >= ZScore_Period)
      {
         double m=0;
         for(int j=0;j<ZScore_Period;j++) m+=cl[j];
         m/=ZScore_Period;

         double v=0;
         for(int j=0;j<ZScore_Period;j++) v+=MathPow(cl[j]-m,2);
         v/=ZScore_Period;

         double sd=MathSqrt(v);
         if(sd>0) D[idx].bnfZScore=(D[idx].bnfPrice-m)/sd;
      }

      D[idx].bnfZLong  = (D[idx].bnfZScore <= ZScore_OS);
      D[idx].bnfZShort = (D[idx].bnfZScore >= ZScore_OB);
   }

   bool zOkL = !ZScore_Enable || !ZScore_FilterSignals || D[idx].bnfZLong;
   bool zOkS = !ZScore_Enable || !ZScore_FilterSignals || D[idx].bnfZShort;

   double hRec=0;
   for(int j=1;j<=LookbackBars;j++)
   {
      double h=iHigh(sym,CalcTF,j);
      if(h>hRec) hRec=h;
   }

   bool dropOkL = (hRec>0) && ((hRec - D[idx].bnfPrice) >= DropThreshold * atr);
   bool notTooFarL = (D[idx].bnfDropPct >= -DropMaxPct);
   bool rsiOkL = (D[idx].bnfRSI <= BNF_RSI_OS + 15.0);

   if(dropOkL && notTooFarL && belowMA && zOkL && rsiOkL)
      D[idx].bnfMeanRevLong = true;

   if(ZScore_Enable && D[idx].bnfZLong && notTooFarL)
      D[idx].bnfMeanRevLong = true;

   double supLow=DBL_MAX;
   for(int j=2;j<=SR_Lookback+1;j++)
   {
      double l=iLow(sym,CalcTF,j);
      if(l<supLow) supLow=l;
   }

   D[idx].bnfSupportLevel = supLow;
   double prevCl=iClose(sym,CalcTF,1), prevLo=iLow(sym,CalcTF,1);
   bool brokeSup = (prevLo < supLow*(1.0-SupportBreakPct/100.0));
   bool recovL   = (D[idx].bnfPrice > prevCl*(1.0+RecoveryMinPct/100.0));

   if(brokeSup && recovL && D[idx].bnfPrice > prevLo && belowMA && zOkL)
      D[idx].bnfSupportLong = true;

   double lRec=DBL_MAX;
   for(int j=1;j<=LookbackBars;j++)
   {
      double l=iLow(sym,CalcTF,j);
      if(l<lRec) lRec=l;
   }

   bool riseOkS = (lRec<DBL_MAX) && ((D[idx].bnfPrice - lRec) >= DropThreshold * atr);
   bool notTooFarS = (D[idx].bnfDropPct <= DropMaxPct);
   bool rsiOkS = (D[idx].bnfRSI >= BNF_RSI_OB - 15.0);

   if(riseOkS && notTooFarS && aboveMA && zOkS && rsiOkS)
      D[idx].bnfMeanRevShort = true;

   if(ZScore_Enable && D[idx].bnfZShort && notTooFarS)
      D[idx].bnfMeanRevShort = true;

   double resHigh=0;
   for(int j=2;j<=SR_Lookback+1;j++)
   {
      double h=iHigh(sym,CalcTF,j);
      if(h>resHigh) resHigh=h;
   }

   D[idx].bnfResistLevel = resHigh;
   double prevCh=iClose(sym,CalcTF,1), prevHi=iHigh(sym,CalcTF,1);
   bool brokeRes = (prevHi > resHigh*(1.0+SupportBreakPct/100.0));
   bool recovS   = (D[idx].bnfPrice < prevCh*(1.0-RecoveryMinPct/100.0));

   if(brokeRes && recovS && D[idx].bnfPrice < prevHi && aboveMA && zOkS)
      D[idx].bnfResistShort = true;

   if(PA_Enable)
      D[idx].bnfPAScore = CalcPA(idx, sym, belowMA, aboveMA);

   bool anyL = D[idx].bnfMeanRevLong  || D[idx].bnfSupportLong;
   bool anyS = D[idx].bnfMeanRevShort || D[idx].bnfResistShort;

   bool forteL = anyL && !anyS && (D[idx].bnfPAScore >= PA_MinScoreForForte ||
                                   (ZScore_Enable && D[idx].bnfZScore <= ZScore_OS * 1.3));
   bool forteS = anyS && !anyL && (D[idx].bnfPAScore >= PA_MinScoreForForte ||
                                   (ZScore_Enable && D[idx].bnfZScore >= ZScore_OB * 1.3));

   if(forteL)           D[idx].bnfState = "FORTE_LONG";
   else if(forteS)      D[idx].bnfState = "FORTE_SHORT";
   else if(anyL&&!anyS) D[idx].bnfState = D[idx].bnfMeanRevLong  ? "MEANREV_LONG"  : "SUPPORT_LONG";
   else if(anyS&&!anyL) D[idx].bnfState = D[idx].bnfMeanRevShort ? "MEANREV_SHORT" : "RESIST_SHORT";
   else                 D[idx].bnfState = "ATTESA";
}

int CalcPA(int idx, const string sym, bool blo, bool abo)
{
   int sc=0;

   double o1=iOpen(sym,CalcTF,1),  c1=iClose(sym,CalcTF,1);
   double h1=iHigh(sym,CalcTF,1),  l1=iLow(sym,CalcTF,1);
   double o2=iOpen(sym,CalcTF,2),  c2=iClose(sym,CalcTF,2);
   double b1=MathAbs(c1-o1), b2=MathAbs(c2-o2), rng=h1-l1;

   if(blo && c2<o2 && c1>o1 && b1>=b2*EngulfingMinSize && c1>o2 && o1<c2) sc+=8;
   if(abo && c2>o2 && c1<o1 && b1>=b2*EngulfingMinSize && c1<o2 && o1>c2) sc+=8;

   if(rng>0 && b1>0)
   {
      double lw=MathMin(o1,c1)-l1, uw=h1-MathMax(o1,c1);
      if(blo && lw>=b1*PinBarRatio && uw<=b1*0.5) sc+=8;
      if(abo && uw>=b1*PinBarRatio && lw<=b1*0.5) sc+=8;
   }

   double sh1=0,sh2=0,sl1=0,sl2=0;
   int ch=0,cl=0;

   for(int j=2;j<PA_StructureLookback*4&&(ch<2||cl<2);j++)
   {
      double hj=iHigh(sym,CalcTF,j), lj=iLow(sym,CalcTF,j);
      if(ch<2&&hj>iHigh(sym,CalcTF,j-1)&&hj>iHigh(sym,CalcTF,j+1))
      {
         if(ch==0) sh1=hj; else sh2=hj;
         ch++;
      }
      if(cl<2&&lj<iLow(sym,CalcTF,j-1)&&lj<iLow(sym,CalcTF,j+1))
      {
         if(cl==0) sl1=lj; else sl2=lj;
         cl++;
      }
   }

   if(ch>=2&&cl>=2)
   {
      if(blo && sh1>sh2 && sl1>sl2) sc+=5;
      if(abo && sl1<sl2 && sh1<sh2) sc+=5;
   }

   double cv=(double)iVolume(sym,CalcTF,0);
   double av=0;
   for(int j=1;j<=PA_VolumePeriods;j++) av+=(double)iVolume(sym,CalcTF,j);
   av/=PA_VolumePeriods;

   if(av>0 && cv>av*2.0) sc+=5;
   if(D[idx].bnfSupportLong  && av>0 && cv>av*1.5) sc+=10;
   if(D[idx].bnfResistShort  && av>0 && cv>av*1.5) sc+=10;

   return MathMin(sc, 35);
}

//============================================================
// TITANFX ENGINE
//============================================================
void CalcTitan(int idx)
{
   string sym = D[idx].real;

   D[idx].tScore=0;
   D[idx].tDir="NEUT";
   D[idx].tReg="---";
   D[idx].tStr="WEAK";
   D[idx].tEntry="---";

   if(H[idx].t_rsi==INVALID_HANDLE || H[idx].t_macd==INVALID_HANDLE) return;

   double rb[];
   ArraySetAsSeries(rb,true);
   if(CopyBuffer(H[idx].t_rsi,0,0,1,rb)<1) return;
   D[idx].tRSI = rb[0];

   double mm[],ms[];
   ArraySetAsSeries(mm,true);
   ArraySetAsSeries(ms,true);
   if(CopyBuffer(H[idx].t_macd,0,0,2,mm)<2) return;
   if(CopyBuffer(H[idx].t_macd,1,0,2,ms)<2) return;

   bool macdCross = (mm[1]<ms[1]&&mm[0]>ms[0]) || (mm[1]>ms[1]&&mm[0]<ms[0]);
   bool macdAccel = (MathAbs(mm[0]) > MathAbs(mm[1]));

   bool atrOK=false;
   if(H[idx].t_atr_h1!=INVALID_HANDLE)
   {
      double ab[];
      ArraySetAsSeries(ab,true);
      if(CopyBuffer(H[idx].t_atr_h1,0,0,1,ab)>=1)
         atrOK=(ab[0]>0.0005);
   }

   D[idx].tEMA200=0;
   if(H[idx].t_ema200!=INVALID_HANDLE)
   {
      double eb[];
      ArraySetAsSeries(eb,true);
      if(CopyBuffer(H[idx].t_ema200,0,0,1,eb)>=1)
         D[idx].tEMA200=eb[0];
   }

   double atr4=0, avgAtr4=0;
   if(H[idx].t_atr_h4!=INVALID_HANDLE)
   {
      double ab4[];
      ArraySetAsSeries(ab4,true);
      if(CopyBuffer(H[idx].t_atr_h4,0,0,20,ab4)>=20)
      {
         atr4=ab4[0];
         for(int j=0;j<20;j++) avgAtr4+=ab4[j];
         avgAtr4/=20.0;
      }
   }

   double rsi=D[idx].tRSI, p=D[idx].bnfPrice;
   int sc=0;

   if(rsi>65||rsi<35)  sc+=20;
   if(macdCross)       sc+=30;
   if(atrOK)           sc+=20;

   MqlDateTime tm;
   TimeToStruct(TimeCurrent(),tm);
   if(tm.hour>=8&&tm.hour<=17) sc+=15;

   double bnfZ = D[idx].bnfZScore;
   string dirH4 = (rsi>55)?"LONG":(rsi<45)?"SHORT":"NEUT";
   string dirZ  = (ZScore_Enable && bnfZ < -0.3)?"LONG":(ZScore_Enable && bnfZ > 0.3)?"SHORT":"NEUT";
   string dir;

   if(dirH4==dirZ)                            dir=dirH4;
   else if(dirH4=="NEUT" && dirZ!="NEUT")     dir=dirZ;
   else if(dirZ=="NEUT"  && dirH4!="NEUT")    dir=dirH4;
   else                                       dir="NEUT";

   double ema=D[idx].tEMA200;
   if(ema>0&&p>0&&((dir=="LONG"&&p>ema)||(dir=="SHORT"&&p<ema))) sc+=10;
   if(macdAccel) sc+=5;

   D[idx].tScore = MathMin(sc,100);
   D[idx].tDir   = dir;

   if(ema>0&&p>0)
   {
      double dist=MathAbs(p-ema)/ema;
      if(atr4>0&&avgAtr4>0&&atr4>avgAtr4*1.5) D[idx].tReg="EXPAN";
      else if(dist<0.003)                     D[idx].tReg="RANGE";
      else                                    D[idx].tReg="TREND";
   }

   D[idx].tStr = (D[idx].tScore>=80&&D[idx].tReg=="TREND")?"STRONG":(D[idx].tScore>=60?"MED":"WEAK");

   if(ema>0&&p>0)
   {
      double dist=MathAbs(p-ema)/ema;
      D[idx].tEntry=(dist<0.002?"EARLY":(dist<0.004?"MID":"LATE"));
   }
}

//============================================================
// TITANFX AGENT
//============================================================
void RunAgentLogic()
{
   for(int i=0; i<N; i++)
   {
      if(!gAgentEnabled) continue;

      string sym = D[i].real;
      if(H[i].t_rsi==INVALID_HANDLE || H[i].t_macd==INVALID_HANDLE) continue;

      double rsiBuf[];
      ArraySetAsSeries(rsiBuf,true);
      if(CopyBuffer(H[i].t_rsi,0,0,2,rsiBuf)<2) continue;

      double rsi_now=rsiBuf[0], rsi_prev=rsiBuf[1];

      double mm[],ms[];
      ArraySetAsSeries(mm,true);
      ArraySetAsSeries(ms,true);
      if(CopyBuffer(H[i].t_macd,0,0,2,mm)<2) continue;
      if(CopyBuffer(H[i].t_macd,1,0,2,ms)<2) continue;

      double diff_now=mm[0]-ms[0], diff_prev=mm[1]-ms[1];

      datetime t1[];
      if(CopyTime(sym,TitanTF,1,1,t1)<1) continue;

      bool posOpen=HasPosition(sym);
      if(posOpen)
      {
         D[i].agPending=0;
         D[i].agText="APERTO";
         D[i].agWaitCount=0;
         D[i].agPendingPushed=false;
         continue;
      }

      if(D[i].agFlash>0) D[i].agFlash--;
      else if(D[i].agPending==0) D[i].agText="---";

      if(D[i].agPending==0)
      {
         bool buyEdge  = (rsi_prev>Titan_RSI_OS && rsi_now<=Titan_RSI_OS);
         bool sellEdge = (rsi_prev<Titan_RSI_OB && rsi_now>=Titan_RSI_OB);

         bool bnfLong  = (D[i].bnfState=="FORTE_LONG"||D[i].bnfState=="MEANREV_LONG"||D[i].bnfState=="SUPPORT_LONG");
         bool bnfShort = (D[i].bnfState=="FORTE_SHORT"||D[i].bnfState=="MEANREV_SHORT"||D[i].bnfState=="RESIST_SHORT");

         bool titOkL = (D[i].tDir!="SHORT" && D[i].tScore>=(double)AgentMinScore*0.6);
         bool titOkS = (D[i].tDir!="LONG"  && D[i].tScore>=(double)AgentMinScore*0.6);

         double ema=D[i].tEMA200, px=D[i].bnfPrice;
         bool h4OkL = (ema<=0 || px>ema*0.998);
         bool h4OkS = (ema<=0 || px<ema*1.002);

         if(buyEdge && bnfLong && titOkL && h4OkL)
         {
            D[i].agPending= 1;
            D[i].agWaitCount=1;
            D[i].agText="Att.MACD";
            if(EnableNotifications&&!D[i].agPendingPushed)
            {
               SendNotification(StringFormat("%s BUY pending (RSI=%.1f)",Syms[i],rsi_now));
               D[i].agPendingPushed=true;
            }
         }
         else if(buyEdge && (!bnfLong || !titOkL || !h4OkL))
         {
            D[i].agText="FILTRATO";
         }

         if(sellEdge && bnfShort && titOkS && h4OkS)
         {
            D[i].agPending=-1;
            D[i].agWaitCount=1;
            D[i].agText="Att.MACD";
            if(EnableNotifications&&!D[i].agPendingPushed)
            {
               SendNotification(StringFormat("%s SELL pending (RSI=%.1f)",Syms[i],rsi_now));
               D[i].agPendingPushed=true;
            }
         }
         else if(sellEdge && (!bnfShort || !titOkS || !h4OkS))
         {
            D[i].agText="FILTRATO";
         }
      }
      else
      {
         D[i].agWaitCount++;
         if(D[i].agWaitCount>Titan_MaxMACDWaitBars)
         {
            D[i].agPending=0;
            D[i].agWaitCount=0;
            D[i].agText="T.out";
            D[i].agFlash=2;
            D[i].agPendingPushed=false;
            continue;
         }
         D[i].agText=StringFormat("Att.%d/%d",D[i].agWaitCount,Titan_MaxMACDWaitBars);
      }

      if(D[i].agPending!=0 && D[i].agLastBarTime!=t1[0])
      {
         bool crossUp=(diff_prev<=0.0&&diff_now>0.0);
         bool crossDn=(diff_prev>=0.0&&diff_now<=0.0);

         double gateScore = 0.5*(100.0-MathMin(100.0,MathAbs(rsi_now-50.0)*2.0))
                          + 0.3*MathMax(0.0,MathMin(100.0,D[i].agReliab))
                          + 0.2*D[i].tScore;

         bool gatePass = (gateScore >= (double)AgentMinScore);

         if((D[i].agPending==1&&crossUp)||(D[i].agPending==-1&&crossDn))
         {
            if(!gAutoEnabled)
            {
               D[i].agText=StringFormat("Conf.OFF[%.0f]",gateScore);
               D[i].agFlash=3;
               D[i].agPending=0;
               D[i].agLastBarTime=t1[0];
               D[i].agWaitCount=0;
               D[i].agPendingPushed=false;
               continue;
            }

            if(!gatePass)
            {
               D[i].agText=StringFormat("GATE[%.0f]",gateScore);
               D[i].agFlash=2;
               D[i].agLastBarTime=t1[0];
               continue;
            }

            bool isBuy=(D[i].agPending==1);
            bool ok=OpenTrade(sym, isBuy?ORDER_TYPE_BUY:ORDER_TYPE_SELL, i);
            if(ok)
            {
               double speed=MathMin(1.0,5.0/(double)MathMax(1,D[i].agWaitCount));
               bool goodMom=isBuy?(diff_now>diff_prev):(diff_now<diff_prev);
               double dR=10.0*speed+(goodMom?5.0:0.0)-4.0*(1.0-speed);
               D[i].agReliab=MathMax(0.0,MathMin(100.0,D[i].agReliab+dR));

               if(EnableNotifications)
                  SendNotification(StringFormat("%s %s aperto @ %s (RSI+MACD)",
                                   Syms[i],isBuy?"BUY":"SELL",
                                   DoubleToString(SymbolInfoDouble(sym,isBuy?SYMBOL_ASK:SYMBOL_BID),
                                   (int)SymbolInfoInteger(sym,SYMBOL_DIGITS))));
            }

            D[i].agPending=0;
            D[i].agLastBarTime=t1[0];
            D[i].agWaitCount=0;
            D[i].agText="---";
            D[i].agFlash=0;
            D[i].agPendingPushed=false;
         }
      }
   }
}

//============================================================
// MACD CLOSE
//============================================================
void ManageMACDClose()
{
   for(int p=PositionsTotal()-1; p>=0; p--)
   {
      if(!posInfo.SelectByIndex(p)) continue;
      if((long)posInfo.Magic()!=Inp_Magic) continue;

      string sym=posInfo.Symbol();
      int idx=-1;
      for(int i=0;i<N;i++) if(D[i].real==sym){ idx=i; break; }
      if(idx<0||H[idx].t_macd==INVALID_HANDLE) continue;

      double mm[],ms[];
      ArraySetAsSeries(mm,true);
      ArraySetAsSeries(ms,true);
      if(CopyBuffer(H[idx].t_macd,0,0,2,mm)<2) continue;
      if(CopyBuffer(H[idx].t_macd,1,0,2,ms)<2) continue;

      double dn=mm[0]-ms[0], dp=mm[1]-ms[1];

      datetime t1[];
      if(CopyTime(sym,TitanTF,1,1,t1)<1) continue;
      if(D[idx].agLastCloseBar==t1[0]) continue;

      long type=(long)posInfo.PositionType();
      bool closeBuy  =(type==POSITION_TYPE_BUY  && dp>0.0 && dn<=0.0);
      bool closeSell =(type==POSITION_TYPE_SELL && dp<0.0 && dn>=0.0);

      if(closeBuy||closeSell)
      {
         if(trade.PositionClose(sym))
         {
            D[idx].agLastCloseBar=t1[0];

            double prof=posInfo.Profit()+posInfo.Swap()+posInfo.Commission();
            D[idx].agReliab=(prof<0)?MathMax(0.0,D[idx].agReliab-5.0):MathMin(100.0,D[idx].agReliab+2.0);

            if(EnableNotifications)
               SendNotification(StringFormat("%s %s chiusa MACD=0 (P=%.2f)",
                                Syms[idx],(type==POSITION_TYPE_BUY?"BUY":"SELL"),prof));
         }
      }
   }
}

//============================================================
// BREAKOUT MONITOR
//============================================================
void CalcBM(int idx)
{
   string sym = D[idx].real;

   D[idx].bmScore=0;
   D[idx].bmVolOK=false;
   D[idx].bmVolatOK=false;
   D[idx].bmMomOK=false;
   D[idx].bmPatOK=false;
   D[idx].bmStrOK=false;
   D[idx].bmSROK=false;
   D[idx].bmZOK=false;
   D[idx].bmTrend="NEUTRALE";

   long vb[];
   if(CopyTickVolume(sym,CalcTF,0,BM_VolumePeriod+1,vb)<BM_VolumePeriod+1) return;

   double avgV=0;
   for(int j=1;j<=BM_VolumePeriod;j++) avgV+=(double)vb[j];
   avgV/=BM_VolumePeriod;

   double volRatio=(avgV>0)?(double)vb[0]/avgV:0;
   D[idx].bmVolOK=(volRatio>=BM_VolumeMultiplier);

   double totR=0;
   for(int j=0;j<BM_VolumePeriod;j++) totR+=iHigh(sym,CalcTF,j)-iLow(sym,CalcTF,j);
   double avgRangePips=(totR/BM_VolumePeriod)/PipVal(sym);
   D[idx].bmVolatOK=(avgRangePips>=BM_MinVolatilityPips);

   double cN=iClose(sym,CalcTF,0), cP=iClose(sym,CalcTF,BM_MomentumPeriod);
   double momPips=MathAbs(cN-cP)/PipVal(sym);
   D[idx].bmMomOK=(momPips>=BM_MinMomentumPips);

   double cP20=iClose(sym,CalcTF,BM_VolumePeriod);
   D[idx].bmTrend=(cN>cP20?"RIALZISTA":(cN<cP20?"RIBASSISTA":"NEUTRALE"));

   bool isUp=(D[idx].bmTrend=="RIALZISTA"), isDn=(D[idx].bmTrend=="RIBASSISTA");

   double o1=iOpen(sym,CalcTF,1),c1=iClose(sym,CalcTF,1),h1=iHigh(sym,CalcTF,1),l1=iLow(sym,CalcTF,1);
   double o2=iOpen(sym,CalcTF,2),c2=iClose(sym,CalcTF,2);
   double b1=MathAbs(c1-o1),b2=MathAbs(c2-o2),rng=h1-l1;

   bool engB=(c2<o2&&c1>o1&&b1>=b2*1.1&&c1>o2&&o1<c2);
   bool engS=(c2>o2&&c1<o1&&b1>=b2*1.1&&c1<o2&&o1>c2);

   bool pinB=false,pinS=false;
   if(rng>0&&b1>0)
   {
      double lw=MathMin(o1,c1)-l1, uw=h1-MathMax(o1,c1);
      pinB=(lw>=b1*1.5&&uw<=b1*0.6);
      pinS=(uw>=b1*1.5&&lw<=b1*0.6);
   }

   bool consB=(c1>o1&&c2>o2);
   bool consS=(c1<o1&&c2<o2);
   D[idx].bmPatOK=(isUp&&(engB||pinB||consB))||(isDn&&(engS||pinS||consS));

   double sh1=0,sh2=0,sl1=0,sl2=0;
   int ch=0,cl=0;
   int lookStr=MathMin(40, Bars(sym,CalcTF)-3);

   for(int j=2; j<lookStr && (ch<2||cl<2); j++)
   {
      double hj=iHigh(sym,CalcTF,j);
      double lj=iLow(sym,CalcTF,j);
      bool isPeak   = (hj > iHigh(sym,CalcTF,j-1) && hj > iHigh(sym,CalcTF,j+1));
      bool isValley = (lj < iLow(sym,CalcTF,j-1)  && lj < iLow(sym,CalcTF,j+1));

      if(ch<2 && isPeak)   { if(ch==0) sh1=hj; else sh2=hj; ch++; }
      if(cl<2 && isValley) { if(cl==0) sl1=lj; else sl2=lj; cl++; }
   }

   bool swingStr = (isUp && ch>=2 && cl>=2 && sh1>sh2 && sl1>sl2) ||
                   (isDn && ch>=2 && cl>=2 && sl1<sl2 && sh1<sh2);

   bool maSlope = false;
   if(H[idx].bnf_ma != INVALID_HANDLE)
   {
      double maBuf2[];
      ArraySetAsSeries(maBuf2,true);
      if(CopyBuffer(H[idx].bnf_ma, 0, 0, 6, maBuf2) >= 6)
      {
         double slope5 = maBuf2[0] - maBuf2[5];
         double minMove = D[idx].bnfATR * 0.1;
         maSlope = (isUp && slope5 > minMove) || (isDn && slope5 < -minMove);
      }
   }

   D[idx].bmStrOK = swingStr || maSlope;

   double totSR=0;
   for(int j=1;j<=BM_SRLookback;j++) totSR+=iHigh(sym,CalcTF,j)-iLow(sym,CalcTF,j);
   double prx=(totSR/BM_SRLookback)*(BM_SRProximityPct/100.0);

   double bSup=0, bRes=0, px=D[idx].bnfPrice;
   for(int j=2; j<BM_SRLookback; j++)
   {
      double hj=iHigh(sym,CalcTF,j), lj=iLow(sym,CalcTF,j);

      if(hj>px)
      {
         int tc=0;
         for(int k=1;k<BM_SRLookback;k++)
            if(MathAbs(iHigh(sym,CalcTF,k)-hj)<=prx) tc++;
         if(tc>=1&&(bRes==0||hj<bRes)) bRes=hj;
      }

      if(lj<px)
      {
         int tc=0;
         for(int k=1;k<BM_SRLookback;k++)
            if(MathAbs(iLow(sym,CalcTF,k)-lj)<=prx) tc++;
         if(tc>=1&&(bSup==0||lj>bSup)) bSup=lj;
      }
   }

   D[idx].bmSROK = (isUp && bSup>0 && MathAbs(px-bSup)<=prx*4) ||
                   (isDn && bRes>0 && MathAbs(px-bRes)<=prx*4);

   if(ZScore_Enable)
   {
      double z=D[idx].bnfZScore;
      D[idx].bmZOK = (isUp && z < ZScore_OB) || (isDn && z > ZScore_OS);
   }
   else
      D[idx].bmZOK=true;

   int sc=0;
   if(D[idx].bmVolOK)   sc++;
   if(D[idx].bmVolatOK) sc++;
   if(D[idx].bmMomOK)   sc++;
   if(D[idx].bmPatOK)   sc++;
   if(D[idx].bmStrOK)   sc++;
   if(D[idx].bmSROK)    sc++;
   if(D[idx].bmZOK)     sc++;

   D[idx].bmScore=sc;

   if(EnableAutoTPSL && HasPosition(sym) && !gTPSLAlreadySet[idx])
      SetBMTPSL(idx);
}

void SetBMTPSL(int idx)
{
   string sym=D[idx].real;
   if(!PositionSelect(sym)) return;

   double atrSum=0;
   for(int j=1;j<=ATRPeriod;j++)
   {
      double h=iHigh(sym,CalcTF,j),l=iLow(sym,CalcTF,j),c=iClose(sym,CalcTF,j+1);
      atrSum+=MathMax(h-l,MathMax(MathAbs(h-c),MathAbs(l-c)));
   }

   double atr=atrSum/ATRPeriod;
   if(atr<=0) return;

   double openP=PositionGetDouble(POSITION_PRICE_OPEN);
   long   type=(long)PositionGetInteger(POSITION_TYPE);
   int digits=(int)SymbolInfoInteger(sym,SYMBOL_DIGITS);

   double newTP=(type==POSITION_TYPE_BUY)?openP+atr*TPMultiplier:openP-atr*TPMultiplier;
   double newSL=(type==POSITION_TYPE_BUY)?openP-atr*SLMultiplier:openP+atr*SLMultiplier;

   newTP=NormalizeDouble(newTP,digits);
   newSL=NormalizeDouble(newSL,digits);

   MqlTradeRequest req={};
   MqlTradeResult  res={};

   req.action   = TRADE_ACTION_SLTP;
   req.symbol   = sym;
   req.sl       = newSL;
   req.tp       = newTP;
   req.position = PositionGetInteger(POSITION_TICKET);

   if(OrderSend(req,res))
      gTPSLAlreadySet[idx]=true;
}

bool CheckBMDouble(int idx)
{
   string sym=D[idx].real;
   if(!HasPosition(sym)) return false;

   double px=D[idx].bnfPrice, pipSz=PipVal(sym);

   double totR=0;
   for(int j=0;j<BM_VolumePeriod;j++)
      totR+=(iHigh(sym,CalcTF,j)-iLow(sym,CalcTF,j))/pipSz;

   double avgVolatPips=totR/BM_VolumePeriod;
   double currRangePips=(iHigh(sym,CalcTF,0)-iLow(sym,CalcTF,0))/pipSz;

   bool volExplosion=(avgVolatPips>0&&currRangePips/avgVolatPips>=BM_VolExplosionMult&&currRangePips>=BM_MinVolForDouble);

   long vb[];
   if(CopyTickVolume(sym,CalcTF,0,BM_VolumePeriod+1,vb)<BM_VolumePeriod+1) return false;

   double avgV=0;
   for(int j=1;j<=BM_VolumePeriod;j++) avgV+=(double)vb[j];
   avgV/=BM_VolumePeriod;

   bool volOK=(avgV>0&&(double)vb[0]>=avgV*BM_VolumeMultiplier);

   double momPips=MathAbs(px-iClose(sym,CalcTF,BM_MomentumPeriod))/pipSz;
   bool momOK=(momPips>=BM_MinMomentumPips);
   bool zDouble=(!ZScore_Enable)||(MathAbs(D[idx].bnfZScore)>=ZScore_DoubleReq);

   return (volOK && momOK && volExplosion && zDouble);
}

double PipVal(const string sym)
{
   int d=(int)SymbolInfoInteger(sym,SYMBOL_DIGITS);
   double pt=SymbolInfoDouble(sym,SYMBOL_POINT);

   string s=sym;
   StringToUpper(s);

   if(StringFind(s,"XAU")>=0||StringFind(s,"GOLD")>=0) return 1.0;
   if(StringFind(s,"GER")>=0||StringFind(s,"DAX")>=0)  return 1.0;
   if(StringFind(s,"US5")>=0||StringFind(s,"SPX")>=0||StringFind(s,"USA5")>=0) return 1.0;
   if(StringFind(s,"NAS")>=0||StringFind(s,"NDX")>=0||StringFind(s,"USTEC")>=0||StringFind(s,"US10")>=0) return 1.0;
   if(StringFind(s,"OIL")>=0||StringFind(s,"WTI")>=0||StringFind(s,"BRENT")>=0) return 0.01;

   if(d==5||d==3) return pt*10.0;
   return pt;
}

//============================================================
// REVERSAL CONFIRM
//============================================================
int FindLastOppositeCandleShift(const string sym, ENUM_TIMEFRAMES tf, bool forLong, int maxLookback)
{
   for(int sh=2; sh<=maxLookback+1; sh++)
   {
      double o=iOpen(sym,tf,sh);
      double c=iClose(sym,tf,sh);

      if(forLong)
      {
         if(c<o) return sh;
      }
      else
      {
         if(c>o) return sh;
      }
   }
   return -1;
}

void CalcReversalConfirm(int idx)
{
   string sym = D[idx].real;

   D[idx].revSetupLong   = false;
   D[idx].revSetupShort  = false;
   D[idx].revConfirmLong = false;
   D[idx].revConfirmShort= false;
   D[idx].revRefShift    = -1;
   D[idx].revRefHigh     = 0;
   D[idx].revRefLow      = 0;

   bool bnfL=(D[idx].bnfState=="FORTE_LONG" || D[idx].bnfState=="MEANREV_LONG" || D[idx].bnfState=="SUPPORT_LONG");
   bool bnfS=(D[idx].bnfState=="FORTE_SHORT"|| D[idx].bnfState=="MEANREV_SHORT"|| D[idx].bnfState=="RESIST_SHORT");

   bool titOkL = (D[idx].tDir!="SHORT");
   bool titOkS = (D[idx].tDir!="LONG");

   D[idx].revSetupLong  = (bnfL && titOkL && D[idx].bmScore >= Rev_MinBMSetup);
   D[idx].revSetupShort = (bnfS && titOkS && D[idx].bmScore >= Rev_MinBMSetup);

   double o1=iOpen(sym,CalcTF,1), c1=iClose(sym,CalcTF,1), h1=iHigh(sym,CalcTF,1), l1=iLow(sym,CalcTF,1);

   if(D[idx].revSetupLong)
   {
      int refShift = FindLastOppositeCandleShift(sym, CalcTF, true, Rev_LookbackOppCandle);
      if(refShift>0)
      {
         double refH=iHigh(sym,CalcTF,refShift);
         double refL=iLow(sym,CalcTF,refShift);

         D[idx].revRefShift = refShift;
         D[idx].revRefHigh  = refH;
         D[idx].revRefLow   = refL;

         bool enoughBM   = (D[idx].bmScore >= Rev_MinBMConfirm);
         bool lastBull   = (c1 > o1);
         bool closeAbove = (c1 > refH);
         bool highBreak  = (h1 > refH);

         if(enoughBM && lastBull && closeAbove && highBreak)
            D[idx].revConfirmLong = true;
      }
   }

   if(D[idx].revSetupShort)
   {
      int refShift = FindLastOppositeCandleShift(sym, CalcTF, false, Rev_LookbackOppCandle);
      if(refShift>0)
      {
         double refH=iHigh(sym,CalcTF,refShift);
         double refL=iLow(sym,CalcTF,refShift);

         D[idx].revRefShift = refShift;
         D[idx].revRefHigh  = refH;
         D[idx].revRefLow   = refL;

         bool enoughBM   = (D[idx].bmScore >= Rev_MinBMConfirm);
         bool lastBear   = (c1 < o1);
         bool closeBelow = (c1 < refL);
         bool lowBreak   = (l1 < refL);

         if(enoughBM && lastBear && closeBelow && lowBreak)
            D[idx].revConfirmShort = true;
      }
   }
}

//============================================================
// CONFLUENZA TRIPLA + REVERSAL CONFIRM
//============================================================
void CalcConf(int idx)
{
   bool bnfL=(D[idx].bnfState=="FORTE_LONG" || D[idx].bnfState=="MEANREV_LONG" || D[idx].bnfState=="SUPPORT_LONG");
   bool bnfS=(D[idx].bnfState=="FORTE_SHORT"|| D[idx].bnfState=="MEANREV_SHORT"|| D[idx].bnfState=="RESIST_SHORT");
   bool titL=(D[idx].tDir=="LONG"), titS=(D[idx].tDir=="SHORT");
   bool bmL =(D[idx].bmTrend=="RIALZISTA"), bmS=(D[idx].bmTrend=="RIBASSISTA");

   D[idx].cDir  = "NEUTRO";
   D[idx].cSig  = "NO";
   D[idx].opDir = "WAIT";
   D[idx].cCol  = clrDimGray;

   if((bnfL&&(titS||bmS))||(bnfS&&(titL||bmL)))
   {
      D[idx].cDir="CONFLICT";
      D[idx].cSig="CONFLICT";
      D[idx].opDir="WAIT";
      D[idx].cCol=clrGray;
      return;
   }

   if(!bnfL&&!bnfS)
   {
      D[idx].cDir="NEUTRO";
      D[idx].cSig="NO";
      D[idx].opDir="WAIT";
      D[idx].cCol=clrDimGray;
      return;
   }

   D[idx].cDir = bnfL?"LONG":"SHORT";
   bool isL=bnfL;

   bool titAlgn=(isL&&titL)||(!isL&&titS);
   bool bmAlgn =(isL&&bmL) ||(!isL&&bmS);

   bool titFull=(titAlgn&&D[idx].tScore>=Conf_FullScore);
   bool titHalf=(titAlgn&&D[idx].tScore>=Conf_HalfScore);
   bool bmFull =(bmAlgn&&D[idx].bmScore>=Conf_MinBMScore);
   bool bmHalf =(bmAlgn&&D[idx].bmScore>=((Conf_MinBMScore-2 > 2) ? (Conf_MinBMScore-2) : 2));

   if(Req3&&!(titAlgn&&bmAlgn))
   {
      D[idx].cSig="ASPETTA";
      D[idx].opDir="WAIT";
      D[idx].cCol=clrDimGray;
      return;
   }

   if(isL)
   {
      if(D[idx].revConfirmLong)
      {
         D[idx].opDir="LONG";

         if(titFull&&bmFull)      { D[idx].cSig="ENTRA_PIENA"; D[idx].cCol=clrLime; }
         else if(titHalf&&bmHalf) { D[idx].cSig="ENTRA_50";    D[idx].cCol=clrMediumSeaGreen; }
         else                     { D[idx].cSig="ASPETTA";     D[idx].cCol=clrYellow; }
      }
      else if(D[idx].revSetupLong && D[idx].bmScore >= Rev_MinBMConfirm)
      {
         D[idx].cSig="INV_LONG";
         D[idx].opDir="WAIT";
         D[idx].cCol=clrYellow;
      }
      else if(D[idx].revSetupLong)
      {
         D[idx].cSig="ASPETTA";
         D[idx].opDir="WAIT";
         D[idx].cCol=clrYellow;
      }
      else
      {
         D[idx].cSig="ASPETTA";
         D[idx].opDir="WAIT";
         D[idx].cCol=clrYellow;
      }
   }
   else
   {
      if(D[idx].revConfirmShort)
      {
         D[idx].opDir="SHORT";

         if(titFull&&bmFull)      { D[idx].cSig="ENTRA_PIENA"; D[idx].cCol=clrRed; }
         else if(titHalf&&bmHalf) { D[idx].cSig="ENTRA_50";    D[idx].cCol=clrOrangeRed; }
         else                     { D[idx].cSig="ASPETTA";     D[idx].cCol=clrYellow; }
      }
      else if(D[idx].revSetupShort && D[idx].bmScore >= Rev_MinBMConfirm)
      {
         D[idx].cSig="INV_SHORT";
         D[idx].opDir="WAIT";
         D[idx].cCol=clrYellow;
      }
      else if(D[idx].revSetupShort)
      {
         D[idx].cSig="ASPETTA";
         D[idx].opDir="WAIT";
         D[idx].cCol=clrYellow;
      }
      else
      {
         D[idx].cSig="ASPETTA";
         D[idx].opDir="WAIT";
         D[idx].cCol=clrYellow;
      }
   }

   if(EnableNotifications && D[idx].cSig=="ENTRA_PIENA" && TimeCurrent()-D[idx].lastAlert>AlertCooldown*60)
   {
      D[idx].lastAlert=TimeCurrent();
      bool dbl=CheckBMDouble(idx);

      SendNotification(StringFormat("🚀 %s %s CONFIRM! BNF:%s | TIT:%.0f%% %s | BM:%d/7 | REF:%d | Z:%.2f%s",
                       Syms[idx],D[idx].cDir,D[idx].bnfState,D[idx].tScore,D[idx].tStr,
                       D[idx].bmScore,D[idx].revRefShift,D[idx].bnfZScore,dbl?" ⚡RADDOPPIA":""));
   }
}

//============================================================
// AUTO EXECUTOR
//============================================================
void RunAutoExecutor()
{
   int op=0;

   for(int p=0; p<PositionsTotal(); p++)
   {
      if(PositionGetSymbol(p)!="" && PositionGetInteger(POSITION_MAGIC)==Inp_Magic)
         op++;
   }

   if(op>=MaxOpenTrades) return;

   for(int i=0;i<N&&op<MaxOpenTrades;i++)
   {
      if(D[i].cSig!="ENTRA_PIENA" && D[i].cSig!="ENTRA_50") continue;

      bool confirmed = (D[i].cDir=="LONG"  && D[i].revConfirmLong) ||
                       (D[i].cDir=="SHORT" && D[i].revConfirmShort);
      if(!confirmed) continue;

      string sym=D[i].real;
      if(HasPosition(sym)) continue;

      if(D[i].cSig=="ENTRA_PIENA" && CheckBMDouble(i))
      {
         if(OpenTrade(sym,D[i].cDir=="LONG"?ORDER_TYPE_BUY:ORDER_TYPE_SELL,i))
            op++;
         continue;
      }

      if(OpenTrade(sym,D[i].cDir=="LONG"?ORDER_TYPE_BUY:ORDER_TYPE_SELL,i))
         op++;
   }
}

double CalculateRiskLot(const string sym, const string dir)
{
   double equity=AccountInfoDouble(ACCOUNT_EQUITY);
   double riskMoney=equity*(Risk_Percent/100.0);
   double point=SymbolInfoDouble(sym,SYMBOL_POINT);

   double atr4=0;
   int idx=-1;
   for(int i=0;i<N;i++) if(D[i].real==sym){ idx=i; break; }

   if(idx>=0&&H[idx].t_atr_h4!=INVALID_HANDLE)
   {
      double ab[];
      ArraySetAsSeries(ab,true);
      if(CopyBuffer(H[idx].t_atr_h4,0,0,1,ab)>=1) atr4=ab[0];
   }

   double stopD=atr4>0?atr4*1.2:(Inp_SL_Points>0?Inp_SL_Points*point:50*point);

   double tickValue=SymbolInfoDouble(sym,SYMBOL_TRADE_TICK_VALUE);
   double tickSize =SymbolInfoDouble(sym,SYMBOL_TRADE_TICK_SIZE);
   if(tickSize<=0) tickSize=point;

   double slInPoints=stopD/tickSize;
   double lot=riskMoney/(slInPoints*tickValue);

   if(lot<=0) lot=Inp_LotSize;
   return lot;
}

bool OpenTrade(const string sym, ENUM_ORDER_TYPE type, int idx)
{
   trade.SetExpertMagicNumber(Inp_Magic);
   trade.SetDeviationInPoints(Inp_Slippage);

   double lot=CalculateRiskLot(sym,type==ORDER_TYPE_BUY?"LONG":"SHORT");

   if(Inp_AutoAdjustVol)
   {
      double vm=SymbolInfoDouble(sym,SYMBOL_VOLUME_MIN);
      double vx=SymbolInfoDouble(sym,SYMBOL_VOLUME_MAX);
      double vs=SymbolInfoDouble(sym,SYMBOL_VOLUME_STEP);
      if(vs<=0) vs=0.01;

      lot=MathMax(vm,MathMin(vx,lot));
      lot=MathFloor((lot-vm+1e-12)/vs)*vs+vm;
   }

   double atr4=0;
   if(H[idx].t_atr_h4!=INVALID_HANDLE)
   {
      double ab[];
      ArraySetAsSeries(ab,true);
      if(CopyBuffer(H[idx].t_atr_h4,0,0,1,ab)>=1) atr4=ab[0];
   }

   double pt=SymbolInfoDouble(sym,SYMBOL_POINT), sd=atr4>0?atr4*1.2:0;

   if(type==ORDER_TYPE_BUY)
   {
      double a=SymbolInfoDouble(sym,SYMBOL_ASK);
      double sl=(Inp_SL_Points>0)?a-Inp_SL_Points*pt:(sd>0?a-sd:0);
      double tp=(Inp_TP_Points>0)?a+Inp_TP_Points*pt:(sd>0?a+sd*RR_Multiplier:0);
      return trade.Buy(lot,sym,a,sl,tp,"BNF_TITANFx_Unified");
   }
   else
   {
      double b=SymbolInfoDouble(sym,SYMBOL_BID);
      double sl=(Inp_SL_Points>0)?b+Inp_SL_Points*pt:(sd>0?b+sd:0);
      double tp=(Inp_TP_Points>0)?b-Inp_TP_Points*pt:(sd>0?b-sd*RR_Multiplier:0);
      return trade.Sell(lot,sym,b,sl,tp,"BNF_TITANFx_Unified");
   }
}

bool HasPosition(const string sym)
{
   for(int p=0;p<PositionsTotal();p++)
      if(PositionGetSymbol(p)==sym&&PositionGetInteger(POSITION_MAGIC)==Inp_Magic)
         return true;
   return false;
}

//============================================================
// PANNELLO UI
//============================================================
void RecalcSize()
{
   int cw=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   int ch=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
   PW=cw-PriceScaleWidth-PM*2;
   PH=ch-PM*2;
   CalcCW();
}

void BuildPanel()
{
   RecalcSize();
   int bw=BlockW();

   MkR(PFX+"BG",PM,PM,PW,PH,ColBG,C'35,38,55');
   MkR(PFX+"HD",PM,PM,PW,TTL,ColHeader,ColHeader);

   MkL(PFX+"T1","⚡ BNF_TITANFx_Unified v2.9",PM+12,PM+8,clrGold,18,true);
   MkL(PFX+"T2","Confluenza Tripla + Reversal Confirm Candle + WAIT operativo",PM+12,PM+32,clrSilver,10,false);
   MkL(PFX+"T3",StringFormat("Z:%s  BNF:%s  TIT:%s  SetupBM:%d/7  ConfirmBM:%d/7  Req3:%s  Agent:%s",
       ZScore_Enable?"ON":"OFF",EnumToString(CalcTF),EnumToString(TitanTF),
       Rev_MinBMSetup,Rev_MinBMConfirm,Req3?"SI":"NO",AgentEnabled?"ON":"OFF"),
       PM+12,PM+52,clrDimGray,10,false);

   int bW=100, bH=22, bGap=6, bY2=PM+10;
   int b3x=PW+PM-bW-6;
   int b2x=b3x-bW-bGap;
   int b1x=b2x-bW-bGap;

   MkB(PFX+"AUTO", gAutoEnabled?"AUTO:ON":"AUTO:OFF",   b1x,bY2,bW,bH,gAutoEnabled?clrDarkGreen:clrMaroon);
   MkB(PFX+"AGENT",gAgentEnabled?"AGENT:ON":"AGENT:OFF",b2x,bY2,bW,bH,gAgentEnabled?clrDarkGreen:clrMaroon);
   MkB(PFX+"RST",  "RESET",                             b3x,bY2,bW,bH,C'120,30,30');

   MkL(PFX+"CONN","● CONNECTED",b1x-155,PM+8, clrLime,10,false);
   MkL(PFX+"TIME","---",         b1x-155,PM+24,clrDimGray,9,false);

   int lY=PM+TTL+4;
   MkL(PFX+"L1","⬛ ATTESA",   20,lY,clrSilver,10,false);
   MkL(PFX+"L2","⏳ ASPETTA", 105,lY,clrYellow,10,true);
   MkL(PFX+"L3","◑ 50%",     195,lY,clrMediumSeaGreen,10,true);
   MkL(PFX+"L4","✅ PIENA",   260,lY,clrLime,10,true);
   MkL(PFX+"L5","⚔ CONFLICT",330,lY,clrGray,10,false);
   MkL(PFX+"L6","↺ INVERS.", 430,lY,clrAqua,10,true);

   int t5X=540;
   MkL(PFX+"TOP5_LBL","TOP 5:",t5X,lY,C'255,215,0',10,true);
   t5X+=58;
   for(int t=0;t<5;t++)
   {
      MkL(PFX+"TOP5_"+IntegerToString(t),"---",t5X,lY,C'140,150,165',10,false);
      t5X+=150;
   }

   string hdr[11]={"SYM","BNF","Z","RSI","T%","DIR","REG","AGT","BM","CONF","BTN"};
   int hY=PM+TTL+CTR;

   MkR(PFX+"HL",PM,     hY,bw,HDR,C'30,33,52',C'30,33,52');
   MkR(PFX+"HR",PM+bw+6,hY,bw,HDR,C'30,33,52',C'30,33,52');

   for(int col=0;col<2;col++)
   {
      int xc=PM+col*(bw+6)+3;
      for(int c=0;c<NC;c++)
      {
         MkL(PFX+"H"+IntegerToString(col*NC+c),hdr[c],xc+1,hY+8,clrGold,10,true);
         xc+=CW[c]+CG;
      }
   }

   int rY0=hY+HDR, rows=(N+1)/2;
   string lbl[10]={"SYM","BNF","ZSC","RSI","TSC","DIR","REG","AGT","BMS","CON"};

   for(int i=0;i<N;i++)
   {
      int col=(i<rows)?0:1, row=(i<rows)?i:i-rows;
      int rX=PM+col*(bw+6), rY=rY0+row*RH;
      string si=IntegerToString(i);

      MkR(PFX+"RBG_"+si,rX,rY,bw,RH-1,ColBG,ColBG);

      int xc=rX+3;
      for(int c=0;c<10;c++)
      {
         MkL(PFX+lbl[c]+"_"+si,"---",xc,rY+6,clrSilver,9,false);
         xc+=CW[c]+CG;
      }

      MkB(PFX+"BTN_"+si,"▶",xc,rY+2,CW[10]-2,RH-4,clrDimGray);
      MkR(PFX+"SEP_"+si,rX,rY+RH-1,bw,1,C'25,28,42',C'25,28,42');
   }

   gPanelBuilt=true;
   gLastPW=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   gLastPH=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
}

double CalcTop5Score(int i)
{
   double sc=D[i].tScore*0.5;

   if(D[i].bmScore>0) sc+=(double)D[i].bmScore/7.0*30.0;

   if(D[i].bnfState=="FORTE_LONG"||D[i].bnfState=="FORTE_SHORT") sc+=20.0;
   else if(D[i].bnfState!="ATTESA") sc+=10.0;

   if(ZScore_Enable) sc+=MathMin(10.0,MathAbs(D[i].bnfZScore)*4.0);

   if(D[i].cSig=="ENTRA_PIENA") sc+=25.0;
   else if(D[i].cSig=="ENTRA_50") sc+=10.0;
   else if(D[i].cSig=="INV_LONG"||D[i].cSig=="INV_SHORT") sc+=8.0;

   return sc;
}

string BmDetailStr(int i)
{
   string s="";
   s += D[i].bmVolOK   ? "V" : "v";
   s += D[i].bmVolatOK ? "L" : "l";
   s += D[i].bmMomOK   ? "M" : "m";
   s += D[i].bmPatOK   ? "P" : "p";
   s += D[i].bmStrOK   ? "S" : "s";
   s += D[i].bmSROK    ? "R" : "r";
   s += D[i].bmZOK     ? "Z" : "z";
   return s;
}

void RefreshPanel()
{
   bool conn=(bool)TerminalInfoInteger(TERMINAL_CONNECTED);
   SetL(PFX+"CONN",conn?"● CONNECTED":"● DISCONNECTED",conn?clrLime:clrRed);

   UpdateHdrBtns();

   int sig=0;

   for(int i=0;i<N;i++)
   {
      string si=IntegerToString(i);

      color rBG=((i%2)==0)?ColRowEven:ColRowOdd;
      if(D[i].cSig=="ENTRA_PIENA") rBG=(D[i].cDir=="LONG")?C'8,40,8':C'50,8,8';
      else if(D[i].cSig=="ENTRA_50") rBG=(D[i].cDir=="LONG")?C'5,25,5':C'30,5,5';
      else if(D[i].cSig=="INV_LONG"||D[i].cSig=="INV_SHORT") rBG=C'35,28,4';
      else if(D[i].cSig=="ASPETTA") rBG=C'18,18,5';

      ObjectSetInteger(0,PFX+"RBG_"+si,OBJPROP_BGCOLOR,rBG);
      ObjectSetInteger(0,PFX+"RBG_"+si,OBJPROP_BORDER_COLOR,rBG);

      color sC=(D[i].cSig=="ENTRA_PIENA")?((D[i].cDir=="LONG")?clrGold:clrRed)
             :(D[i].cSig=="ENTRA_50")?((D[i].cDir=="LONG")?clrLimeGreen:clrOrangeRed)
             :(D[i].cSig=="INV_LONG"||D[i].cSig=="INV_SHORT")?clrYellow
             :clrWhite;

      SetL(PFX+"SYM_"+si,Syms[i],sC);

      string bs=D[i].bnfState,bt="ATT"; color bc=clrDimGray;
      if(bs=="FORTE_LONG")         { bt="★FRT.L"; bc=clrGold; }
      else if(bs=="MEANREV_LONG")  { bt="MR.L";   bc=clrLimeGreen; }
      else if(bs=="SUPPORT_LONG")  { bt="SUP.L";  bc=clrGreen; }
      else if(bs=="FORTE_SHORT")   { bt="★FRT.S"; bc=clrRed; }
      else if(bs=="MEANREV_SHORT") { bt="MR.S";   bc=clrOrangeRed; }
      else if(bs=="RESIST_SHORT")  { bt="RES.S";  bc=clrOrange; }
      else
      {
         if(ZScore_Enable && D[i].bnfZScore <= -0.3)      { bt="z↓w"; bc=C'80,120,80'; }
         else if(ZScore_Enable && D[i].bnfZScore >= 0.3)  { bt="z↑w"; bc=C'120,80,80'; }
         else                                             { bt="ATT"; bc=clrDimGray; }
      }
      SetL(PFX+"BNF_"+si,bt,bc);

      string zt="---"; color zc=clrDimGray;
      if(ZScore_Enable&&D[i].bnfMA>0)
      {
         double z=D[i].bnfZScore;
         zt=DoubleToString(z,2);
         zc=(z<=ZScore_OS*1.5)?clrAqua:
            (z<=ZScore_OS)?clrLimeGreen:
            (z>=ZScore_OB*1.5)?clrMagenta:
            (z>=ZScore_OB)?clrOrangeRed:
            (z<-0.5)?clrOrange:
            (z>0.5)?clrTomato:clrSilver;
      }
      SetL(PFX+"ZSC_"+si,zt,zc);

      color rc=(D[i].bnfRSI<BNF_RSI_OS)?clrDeepSkyBlue:(D[i].bnfRSI>BNF_RSI_OB)?clrTomato:clrSilver;
      SetL(PFX+"RSI_"+si,D[i].bnfRSI>0?DoubleToString(D[i].bnfRSI,1):"---",rc);

      double ts=D[i].tScore;
      SetL(PFX+"TSC_"+si,ts>0?IntegerToString((int)ts)+"%":"---",(ts>=80)?clrLime:(ts>=60)?clrOrange:clrAqua);

      // DIR operativa: LONG/SHORT solo se confermato davvero
      string dirTxt = "WAIT";
      color  dirCol = clrGray;
      if(D[i].opDir=="LONG")      { dirTxt="LONG"; dirCol=clrDeepSkyBlue; }
      else if(D[i].opDir=="SHORT"){ dirTxt="SHORT"; dirCol=clrTomato; }
      else if(D[i].cSig=="INV_LONG"){ dirTxt="PRE-L"; dirCol=clrYellow; }
      else if(D[i].cSig=="INV_SHORT"){ dirTxt="PRE-S"; dirCol=clrYellow; }
      else if(D[i].revSetupLong || D[i].revSetupShort){ dirTxt="WAIT"; dirCol=clrYellow; }
      SetL(PFX+"DIR_"+si,dirTxt,dirCol);

      string regTxt=D[i].tReg; color regC=clrGray;
      if(D[i].tReg=="TREND")      { regTxt="TRD"; regC=clrLime; }
      else if(D[i].tReg=="EXPAN") { regTxt="EXP"; regC=clrGold; }
      else if(D[i].tReg=="RANGE") { regTxt="RNG"; regC=clrGray; }
      SetL(PFX+"REG_"+si,regTxt,regC);

      string agTxt=D[i].agText; color agC=clrSilver;
      double ema=D[i].tEMA200, px=D[i].bnfPrice;
      string h4d=(ema>0&&px>0)?((px>ema)?"↑":(px<ema)?"↓":""):"";

      if(HasPosition(D[i].real))  { agTxt="OPEN"+h4d; agC=clrYellow; }
      else if(D[i].agPending== 1) { agTxt="BUY"+h4d;  agC=clrLimeGreen; }
      else if(D[i].agPending==-1) { agTxt="SEL"+h4d;  agC=clrTomato; }
      else if(D[i].agText=="FILTRATO"){ agTxt="FLT"+h4d; agC=clrGray; }
      else if(D[i].agText=="T.out")   { agTxt="T/O"+h4d; agC=clrGray; }
      else if(D[i].agText!="---"&&D[i].agText!=""){ agTxt=D[i].agText+h4d; agC=clrOrange; }
      else { agTxt=h4d==""?"---":"---"+h4d; agC=(D[i].agReliab>=70)?clrLime:(D[i].agReliab<40)?clrRed:clrGold; }
      SetL(PFX+"AGT_"+si,agTxt,agC);

      int bms=D[i].bmScore;
      bool dbl=CheckBMDouble(i);
      string bmTxt=(bms>0)?IntegerToString(bms)+"/7"+(dbl?"⚡":""):"---";
      color bmC=(bms>=7)?clrAqua:(bms>=5)?clrOrange:(bms>=Conf_MinBMScore)?clrYellow:clrDimGray;
      SetL(PFX+"BMS_"+si,bmTxt,bmC);

      string ct="·"; color cc=clrDimGray;
      if(D[i].cSig=="ENTRA_PIENA")
      {
         ct=(D[i].cDir=="LONG")?"BUY":"SELL";
         cc=D[i].cCol;
         sig++;
      }
      else if(D[i].cSig=="ENTRA_50")
      {
         ct=(D[i].cDir=="LONG")?"B50":"S50";
         cc=D[i].cCol;
         sig++;
      }
      else if(D[i].cSig=="INV_LONG")
      {
         ct="INV-L";
         cc=clrYellow;
      }
      else if(D[i].cSig=="INV_SHORT")
      {
         ct="INV-S";
         cc=clrYellow;
      }
      else if(D[i].cSig=="ASPETTA")
      {
         ct="WAIT";
         cc=clrYellow;
      }
      else if(D[i].cSig=="CONFLICT")
      {
         ct="⚔";
         cc=clrGray;
      }

      SetL(PFX+"CON_"+si,ct,cc);

      string bTxt="▶"; color bBG=clrDimGray;

      if(D[i].cSig=="ENTRA_PIENA"&&D[i].cDir=="LONG")       { bTxt="BUY";  bBG=C'10,80,10'; }
      else if(D[i].cSig=="ENTRA_PIENA"&&D[i].cDir=="SHORT") { bTxt="SELL"; bBG=C'100,10,10'; }
      else if(D[i].cSig=="ENTRA_50"&&D[i].cDir=="LONG")     { bTxt="B50";  bBG=C'5,55,5'; }
      else if(D[i].cSig=="ENTRA_50"&&D[i].cDir=="SHORT")    { bTxt="S50";  bBG=C'65,5,5'; }
      else if(D[i].cSig=="INV_LONG")                        { bTxt="INV↑";  bBG=C'90,70,5'; }
      else if(D[i].cSig=="INV_SHORT")                       { bTxt="INV↓";  bBG=C'90,70,5'; }
      else if(D[i].cSig=="ASPETTA")                         { bTxt="WAIT";  bBG=clrDimGray; }
      else if(D[i].agPending!=0)                            { bTxt=(D[i].agPending==1)?"B▶":"S▶"; bBG=(D[i].agPending==1)?clrDarkGreen:clrMaroon; }

      ObjectSetString(0,PFX+"BTN_"+si,OBJPROP_TEXT,bTxt);
      ObjectSetInteger(0,PFX+"BTN_"+si,OBJPROP_BGCOLOR,bBG);
   }

   ObjectSetString(0,PFX+"TIME",OBJPROP_TEXT,
      StringFormat("Segnali:%d | AUTO:%s | %s",sig,gAutoEnabled?"ON":"OFF",TimeToString(TimeCurrent(),TIME_MINUTES|TIME_SECONDS)));

   double scores[];
   int    order[];
   ArrayResize(scores,N);
   ArrayResize(order,N);

   for(int ii=0;ii<N;ii++)
   {
      scores[ii]=CalcTop5Score(ii);
      order[ii]=ii;
   }

   for(int a=0;a<N-1;a++)
      for(int b=a+1;b<N;b++)
         if(scores[order[b]]>scores[order[a]])
         {
            int tmp=order[a];
            order[a]=order[b];
            order[b]=tmp;
         }

   for(int t=0;t<5;t++)
   {
      string lname=PFX+"TOP5_"+IntegerToString(t);
      if(t<N)
      {
         int ii=order[t];
         string dir=(D[ii].cDir=="LONG")?"▲":(D[ii].cDir=="SHORT")?"▼":"·";
         string txt=StringFormat("%s %s %.0f%%",Syms[ii],dir,D[ii].tScore);

         color  col=(D[ii].cSig=="ENTRA_PIENA")?clrLime:
                    (D[ii].cSig=="ENTRA_50")   ?clrOrange:
                    (D[ii].cSig=="INV_LONG"||D[ii].cSig=="INV_SHORT")?clrYellow:
                    (D[ii].tScore>=60)         ?C'0,200,255':C'140,150,165';

         ObjectSetString (0,lname,OBJPROP_TEXT, txt);
         ObjectSetInteger(0,lname,OBJPROP_COLOR,col);
      }
      else
      {
         ObjectSetString(0,lname,OBJPROP_TEXT,"---");
         ObjectSetInteger(0,lname,OBJPROP_COLOR,clrGray);
      }
   }
}

void UpdateHdrBtns()
{
   UpdB(PFX+"AUTO", gAutoEnabled?"AUTO:ON":"AUTO:OFF",   gAutoEnabled?clrDarkGreen:clrMaroon);
   UpdB(PFX+"AGENT",gAgentEnabled?"AGENT:ON":"AGENT:OFF",gAgentEnabled?clrDarkGreen:clrMaroon);
}

void SetL(string n,string t,color c)
{
   ObjectSetString(0,n,OBJPROP_TEXT,t);
   ObjectSetInteger(0,n,OBJPROP_COLOR,c);
}

void UpdB(string n,string t,color bg)
{
   ObjectSetString(0,n,OBJPROP_TEXT,t);
   ObjectSetInteger(0,n,OBJPROP_BGCOLOR,bg);
}

//============================================================
// RESET & AUTO RESET
//============================================================
void DoReset()
{
   for(int i=0;i<N;i++)
   {
      D[i].bnfState="ATTESA";
      D[i].cSig="NO";
      D[i].cDir="NEUTRO";
      D[i].opDir="WAIT";

      D[i].agPending=0;
      D[i].agText="---";
      D[i].agWaitCount=0;
      D[i].agPendingPushed=false;
      D[i].lastAlert=0;

      D[i].bmTPSLSet=false;
      gTPSLAlreadySet[i]=false;

      D[i].revSetupLong=false;
      D[i].revSetupShort=false;
      D[i].revConfirmLong=false;
      D[i].revConfirmShort=false;
      D[i].revRefShift=-1;
      D[i].revRefHigh=0;
      D[i].revRefLow=0;

      FreeHandles(i);
      InitHandles(i);
   }

   ObjectsDeleteAll(0,PFX);
   BuildPanel();
   Print("BNF_TITANFx_Unified v2.9 - RESET");
}

void CheckAutoReset()
{
   if(!AutoResetEnable) return;

   datetime now=ResetUseLocalTime?TimeLocal():TimeCurrent();
   MqlDateTime dt;
   TimeToStruct(now,dt);

   int ymd=dt.year*10000+dt.mon*100+dt.day;

   if(gLastYMD!=ymd&&dt.hour>=AutoResetHour)
   {
      gLastYMD=ymd;
      DoReset();
      if(EnableNotifications)
         SendNotification("BNF_TITANFx_Unified - AutoReset ore "+IntegerToString(AutoResetHour));
   }
}

//============================================================
// HELPERS
//============================================================
bool EnsureReady(const string sym)
{
   if(sym==""||!SymbolSelect(sym,true)) return false;

   if(Bars(sym,CalcTF)<2)
   {
      MqlRates r[];
      CopyRates(sym,CalcTF,0,200,r);
      CopyRates(sym,PERIOD_H4,0,200,r);
   }

   return Bars(sym,CalcTF)>=1;
}

string ResolveSymbol(const string d)
{
   if(SymbolSelect(d,true)&&SymbolInfoDouble(d,SYMBOL_BID)>0) return d;

   string c[];

   if(d=="GOLD")
   {
      string a[]={"XAUUSD","GOLD","XAUUSDm","XAUUSD.cash"};
      ArrayCopy(c,a);
   }
   else if(d=="Usa500")
   {
      string a[]={"US500","SPX500","Usa500","SP500","US500.cash"};
      ArrayCopy(c,a);
   }
   else if(d=="UsaTec")
   {
      string a[]={"USTEC","US100","NAS100","UsaTec","US100.cash"};
      ArrayCopy(c,a);
   }
   else if(d=="Ger40")
   {
      string a[]={"GER40","DE40","Ger40","GER40.cash","DAX"};
      ArrayCopy(c,a);
   }
   else
   {
      string sfx[]={"m",".r",".ecn",".pro","."};
      for(int s=0;s<5;s++)
      {
         string t=d+sfx[s];
         if(SymbolSelect(t,true)&&SymbolInfoDouble(t,SYMBOL_BID)>0) return t;
      }
      return d;
   }

   for(int j=0;j<ArraySize(c);j++)
      if(SymbolSelect(c[j],true)&&SymbolInfoDouble(c[j],SYMBOL_BID)>0)
         return c[j];

   return d;
}

void ApplyDark(const long id)
{
   ChartSetInteger(id,CHART_MODE,CHART_CANDLES);
   ChartSetInteger(id,CHART_COLOR_BACKGROUND,clrBlack);
   ChartSetInteger(id,CHART_COLOR_FOREGROUND,clrWhite);
   ChartSetInteger(id,CHART_COLOR_GRID,clrDimGray);
   ChartSetInteger(id,CHART_COLOR_CANDLE_BULL,clrOrange);
   ChartSetInteger(id,CHART_COLOR_CANDLE_BEAR,clrWhite);
}

void MkR(string n,int x,int y,int w,int h,color bg,color bd)
{
   if(ObjectFind(0,n)<0)ObjectCreate(0,n,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,n,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,n,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,n,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,n,OBJPROP_BORDER_COLOR,bd);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,n,OBJPROP_BACK,false);
}

void MkL(string n,string t,int x,int y,color c,int sz,bool b)
{
   if(ObjectFind(0,n)<0)ObjectCreate(0,n,OBJ_LABEL,0,0,0);
   ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetString(0,n,OBJPROP_TEXT,t);
   ObjectSetInteger(0,n,OBJPROP_COLOR,c);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE,sz);
   ObjectSetString(0,n,OBJPROP_FONT,b?"Arial Bold":"Arial");
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,n,OBJPROP_BACK,false);
}

void MkB(string n,string t,int x,int y,int w,int h,color bg)
{
   if(ObjectFind(0,n)<0)ObjectCreate(0,n,OBJ_BUTTON,0,0,0);
   ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,x);
   ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,n,OBJPROP_XSIZE,w);
   ObjectSetInteger(0,n,OBJPROP_YSIZE,h);
   ObjectSetString(0,n,OBJPROP_TEXT,t);
   ObjectSetInteger(0,n,OBJPROP_BGCOLOR,bg);
   ObjectSetInteger(0,n,OBJPROP_COLOR,clrWhite);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE,9);
   ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,n,OBJPROP_STATE,false);
   ObjectSetInteger(0,n,OBJPROP_BACK,false);
}
//+------------------------------------------------------------------+