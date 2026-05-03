//+------------------------------------------------------------------+
//|                                                EA_ML_M5_Test.mq5 |
//|                  Simple pure-ML test EA for M5 local XGBoost     |
//+------------------------------------------------------------------+
#property strict

#include <Trade/Trade.mqh>
#include "XGB_M5_Wrapper.mqh"

CTrade trade;

//============================== INPUTS ==============================//
input double InpLots                = 0.50;   // Fixed lot
input double InpTakeProfitMoney     = 25.0;   // TP in account currency
input double InpStopLossPips        = 0.8;   // SL in pips
input int    InpMagicNumber         = 55001;  // Magic number
input bool   InpAllowBuy            = true;   // Allow BUY
input bool   InpAllowSell           = true;   // Allow SELL
input bool   InpUseRegressorLog     = true;   // Log regressor output
input bool   InpOnlyOnePosition     = true;   // Only one open position on symbol
input int    InpSRLookbackBars      = 20;     // Support/Resistance lookback
input int    InpDeviationPoints     = 20;     // Slippage / deviation
input bool   InpPrintFeatureLog     = true;   // Print features and ML scores

input double InpMinBuyProb           = 0.49;   // Minimum pBuy to allow BUY
input double InpMinSellProb          = 0.49;   // Minimum pSell to allow SELL
input double InpMinDecisionGap       = 0.15;   // Min gap between chosen class and second best
input bool   InpUseConfidenceFilter  = true;   // Use probability/gap filters
input bool   InpLogConfidenceDetails = true;   // Print confidence filter details


input bool   InpUseTrendStrengthFilter   = false;   // Filter 1: block counter-trend trades in strong trend
input bool   InpUseExhaustionFilter      = false;   // Filter 2: require weakness/exhaustion before entry
input bool   InpUseEntryTimingFilter     = false;   // Filter 3: avoid bad entry location

input double InpTrendADXMin              = 30.0;
input double InpTrendRet12Min            = 0.00080;

input double InpExhaustionMaxWPRSell     = -10.0;
input double InpExhaustionMinWPRBuy      = -90.0;
input double InpExhaustionMaxStochSell   = 85.0;
input double InpExhaustionMinStochBuy    = 15.0;

input double InpMaxDistResATRForSell     = 1.50;
input double InpMaxDistSupATRForBuy      = 1.50;
input double InpMaxATRMultiplierRet3     = 1.20;


input bool   InpUseDynamicSL                 = true;
input bool   InpSkipUnsafeDynamicSLTrades    = true;

input double InpDynamicSL_BasePips           = 0.8;
input double InpDynamicSL_NormalMultiplier   = 50.0;
input double InpDynamicSL_NoisyMultiplier    = 5.0;
input double InpDynamicSL_UnsafeMultiplier   = 1.0;

input double InpDynSL_MinChosenProb          = 0.42;
input double InpDynSL_MinGap                 = 0.12;

input double InpDynSL_MaxADXForNoisy         = 30.0;
input double InpDynSL_MaxADXForUnsafe        = 44.0;

input double InpDynSL_MinRet3ATRForNoisy     = 0.80;
input double InpDynSL_MaxRet12ATRForNoisy    = 2.50;
input double InpDynSL_MinRet12ATRForUnsafe   = 2.80;

input double InpDynSL_MaxAbsMACDHistATRNoisy = 0.60;
input double InpDynSL_MinAbsMACDHistATRUnsafe= 0.60;

input double InpDynSL_MaxDistResATR_Sell     = 1.50;
input double InpDynSL_MaxDistSupATR_Buy      = 1.50;

input double InpDynSL_MinRSIForSell          = 58.0;
input double InpDynSL_MaxRSIForBuy           = 42.0;

input double InpDynSL_MinCCIForSell          = 60.0;
input double InpDynSL_MaxCCIForBuy           = -60.0;

input double InpDynSL_MinStochForSell        = 75.0;
input double InpDynSL_MaxStochForBuy         = 35.0;

input double InpDynSL_MinWPRForSell          = -20.0;
input double InpDynSL_MaxWPRForBuy           = -80.0;

input bool   InpLogDynamicSLDetails          = true;

input int    InpDynSL_MinExtremeVotes       = 2;
input int    InpDynSL_MinUnsafeVotes        = 1;

input bool   InpDynSL_UseRet3Core           = true;
input bool   InpDynSL_UseDistanceCore       = true;
input bool   InpDynSL_UseGapCore            = true;
input bool   InpDynSL_UseChosenProbCore     = true;

input bool   InpDynSL_RelaxUnsafeByGap      = false;
input double InpDynSL_StrongGapOverride     = 0.28;
input double InpDynSL_StrongProbOverride    = 0.56;


input bool   InpDynSL_EnableBadNormalFilter          = true;

// SELL bad-normal detector
input int    InpDynSL_MinExtremeVotesForBadSell      = 3;
input int    InpDynSL_MinUnsafeVotesForBadSell       = 2;
input double InpDynSL_MinADXForBadSell               = 30.0;
input double InpDynSL_MinRet12ATRForBadSell          = 1.80;
input double InpDynSL_MaxDistResATRForBadSell        = 1.50;

// BUY bad-normal detector
input int    InpDynSL_MaxExtremeVotesForBadBuy       = 1;
input int    InpDynSL_MinUnsafeVotesForBadBuy        = 2;
input double InpDynSL_MinDistSupATRForBadBuy         = 3.00;
input double InpDynSL_MinRet12ATRForBadBuy           = 3.00;


// optional extra protection
input bool   InpDynSL_LogBadNormalReclassify         = true;

input bool   InpDynSL_EnableFallingKnifeBuyFilter    = true;

input int    InpDynSL_MinExtremeVotesForKnifeBuy     = 3;
input double InpDynSL_MaxDistSupATRForKnifeBuy       = 1.00;
input double InpDynSL_MinRet12ATRForKnifeBuy         = 2.50;
input bool   InpDynSL_RequireMACDHistNegForKnifeBuy  = true;
input bool   InpDynSL_RequireBelowEMAForKnifeBuy     = true;

input bool   InpDynSL_LogFallingKnifeBuyReclassify   = true;


input bool   InpDynSL_EnableStrongUptrendSellFilter   = true;

input int    InpDynSL_MinExtremeVotesForUptrendSell   = 2;
input double InpDynSL_MinADXForUptrendSell            = 30.0;
input double InpDynSL_MinRet12ATRForUptrendSell       = 2.0;
input bool   InpDynSL_RequireMACDHistPosForUptrendSell= true;
//input bool   InpDynSL_RequireAboveEMAForUptrendSell   = true;
input double InpDynSL_MaxDistResATRForUptrendSell     = 0.8;

input bool   InpDynSL_LogStrongUptrendSellReclassify  = true;


input bool   InpDynSL_EnableWeakSellFilter            = false;
input int    InpDynSL_MaxExtremeVotesForWeakSell      = 1;
input int    InpDynSL_MaxUnsafeVotesForWeakSell       = 1;
input double InpDynSL_MaxADXForWeakSell               = 24.0;
input double InpDynSL_MaxRet12ATRForWeakSell          = 1.6;
input double InpDynSL_MinDistResATRForWeakSell        = 2.0;
input bool   InpDynSL_LogWeakSellReclassify           = true;


input bool   InpDynSL_EnableWeakReboundBuyFilter      = false;
input int    InpDynSL_MinExtremeVotesForWeakBuy       = 2;
input double InpDynSL_MinADXForWeakBuy                = 16.0;
input double InpDynSL_MinRet12ATRForWeakBuy           = 2.0;
input double InpDynSL_MaxDistSupATRForWeakBuy         = 2.5;
input bool   InpDynSL_RequireMACDHistNegForWeakBuy    = false;
input bool   InpDynSL_LogWeakReboundBuyReclassify     = true;



input bool   InpDynSL_EnableMidReboundBuyFilter      = true;
input int    InpDynSL_MinVotesForMidReboundBuy       = 2;
input int    InpDynSL_MaxUnsafeVotesForMidReboundBuy = 1;
input double InpDynSL_MaxADXForMidReboundBuy         = 30.0;
input double InpDynSL_MinRet12ATRForMidReboundBuy    = 2.0;
input double InpDynSL_MaxMACDHistATRForMidReboundBuy = 0.15;
input double InpDynSL_MaxDistSupATRForMidReboundBuy  = 1.20;
input bool   InpDynSL_LogMidReboundBuyReclassify     = true;


input bool   InpDynSL_EnableLocalOverboughtSellFilter      = true;
input int    InpDynSL_MinExtremeVotesForLocalOBSell        = 3;
input int    InpDynSL_MaxUnsafeVotesForLocalOBSell         = 0;
input double InpDynSL_MaxDistResATRForLocalOBSell          = 0.70;
input double InpDynSL_MinADXForLocalOBSell                 = 35.0;
input double InpDynSL_MaxRet12ATRForLocalOBSell            = 1.40;
input double InpDynSL_MaxMACDHistATRForLocalOBSell         = 0.15;
input bool   InpDynSL_LogLocalOverboughtSellReclassify     = true;

// patch: catch semi-dangerous sells that fall between the existing sell filters
input bool   InpDynSL_EnableSemiUnsafeSellFilter           = true;
input int    InpDynSL_MinExtremeVotesForSemiUnsafeSell     = 3;
input int    InpDynSL_MinUnsafeVotesForSemiUnsafeSell      = 1;
input double InpDynSL_MinADXForSemiUnsafeSell              = 24.0;
input double InpDynSL_MinRet12ATRForSemiUnsafeSell         = 2.8;
input double InpDynSL_MaxDistResATRForSemiUnsafeSell       = 0.80;
input double InpDynSL_MaxMACDHistATRForSemiUnsafeSell      = 0.40;
input bool   InpDynSL_LogSemiUnsafeSellReclassify          = true;

// patch: catch late/chase sells entered after a down move, far from resistance
input bool   InpDynSL_EnableLateSellChaseFilter            = true;
input int    InpDynSL_MaxExtremeVotesForLateSellChase      = 0;
input int    InpDynSL_MinUnsafeVotesForLateSellChase       = 2;
input double InpDynSL_MaxADXForLateSellChase               = 30.0;
input double InpDynSL_MinRet12ATRForLateSellChase          = 2.5;
input double InpDynSL_MinDistResATRForLateSellChase        = 2.0;
input bool   InpDynSL_RequireMACDHistNegForLateSellChase   = true;
input bool   InpDynSL_LogLateSellChaseReclassify           = true;


input bool   InpDynSL_EnableLocalFadeSellWeakFilter      = true;
input int    InpDynSL_MinExtremeVotesForLocalFadeSell    = 2;
input int    InpDynSL_MaxExtremeVotesForLocalFadeSell    = 2;
input int    InpDynSL_MaxUnsafeVotesForLocalFadeSell     = 0;
input double InpDynSL_MaxDistResATRForLocalFadeSell      = 0.50;
input double InpDynSL_MaxADXForLocalFadeSell             = 26.0;
input double InpDynSL_MaxRet12ATRForLocalFadeSell        = 1.20;
input double InpDynSL_MinCCIForLocalFadeSell             = 100.0;
input double InpDynSL_MinWPRForLocalFadeSell             = -15.0;
input double InpDynSL_MaxMACDHistATRForLocalFadeSell     = 0.20;
input bool   InpDynSL_LogLocalFadeSellWeakReclassify     = true;



//============================= GLOBALS ==============================//
datetime g_lastBarTime = 0;

// Indicator handles
int hRSI       = INVALID_HANDLE;
int hMACD      = INVALID_HANDLE;
int hEMA       = INVALID_HANDLE;
int hATR       = INVALID_HANDLE;
int hADX       = INVALID_HANDLE;
int hCCI       = INVALID_HANDLE;
int hStoch     = INVALID_HANDLE;
int hMomentum  = INVALID_HANDLE;
int hWPR       = INVALID_HANDLE;
int hBands     = INVALID_HANDLE;

//========================= HELPER FUNCTIONS =========================//
double PipSize()
{
   if(_Digits == 3 || _Digits == 5)
      return _Point * 10.0;
   return _Point;
}
//------------------------------------------------------------------//
bool IsNewBar()
{
   datetime t = iTime(_Symbol, PERIOD_M5, 0);
   if(t == 0)
      return false;

   if(t != g_lastBarTime)
   {
      g_lastBarTime = t;
      return true;
   }
   return false;
}

bool ShouldReclassifyLocalFadeSellWeakToUnsafe(
   int decision,
   int extremeVotes,
   int unsafeVotes,
   double ADX,
   double CCI,
   double Williams_R,
   double ret12ATR,
   double macdHistATR,
   double Dist_to_resistance_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableLocalFadeSellWeakFilter)
      return false;

   if(decision != 0) // doar SELL
      return false;

   bool localFadeSellWeak =
      (extremeVotes >= InpDynSL_MinExtremeVotesForLocalFadeSell) &&
      (extremeVotes <= InpDynSL_MaxExtremeVotesForLocalFadeSell) &&
      (unsafeVotes <= InpDynSL_MaxUnsafeVotesForLocalFadeSell) &&
      (Dist_to_resistance_ATR <= InpDynSL_MaxDistResATRForLocalFadeSell) &&
      (ADX <= InpDynSL_MaxADXForLocalFadeSell) &&
      (ret12ATR <= InpDynSL_MaxRet12ATRForLocalFadeSell) &&
      (CCI >= InpDynSL_MinCCIForLocalFadeSell) &&
      (Williams_R >= InpDynSL_MinWPRForLocalFadeSell) &&
      (macdHistATR <= InpDynSL_MaxMACDHistATRForLocalFadeSell);

   if(localFadeSellWeak)
   {
      reason = StringFormat(
         "LOCAL_FADE_SELL_WEAK->UNSAFE | votes=%d unsafeVotes=%d ADX=%.2f CCI=%.2f WPR=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f",
         extremeVotes, unsafeVotes, ADX, CCI, Williams_R, ret12ATR, macdHistATR, Dist_to_resistance_ATR
      );
      return true;
   }

   return false;
}


bool ShouldReclassifyLocalOverboughtSellToUnsafe(
   int decision,
   int extremeVotes,
   int unsafeVotes,
   double ADX,
   double ret12ATR,
   double macdHistATR,
   double Dist_to_resistance_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableLocalOverboughtSellFilter)
      return false;

   if(decision != 0) // doar SELL
      return false;

   bool localOverboughtSell =
      (extremeVotes >= InpDynSL_MinExtremeVotesForLocalOBSell) &&
      (unsafeVotes <= InpDynSL_MaxUnsafeVotesForLocalOBSell) &&
      (Dist_to_resistance_ATR <= InpDynSL_MaxDistResATRForLocalOBSell) &&
      (ADX >= InpDynSL_MinADXForLocalOBSell) &&
      (ret12ATR <= InpDynSL_MaxRet12ATRForLocalOBSell) &&
      (macdHistATR <= InpDynSL_MaxMACDHistATRForLocalOBSell);

   if(localOverboughtSell)
   {
      reason = StringFormat(
         "LOCAL_OVERBOUGHT_SELL->UNSAFE | votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f",
         extremeVotes, unsafeVotes, ADX, ret12ATR, macdHistATR, Dist_to_resistance_ATR
      );
      return true;
   }

   return false;
}

bool ShouldReclassifySemiUnsafeSellToUnsafe(
   int decision,
   int extremeVotes,
   int unsafeVotes,
   double ADX,
   double ret12ATR,
   double macdHistATR,
   double Dist_to_resistance_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableSemiUnsafeSellFilter)
      return false;

   if(decision != 0) // SELL only
      return false;

   bool semiUnsafeSell =
      (extremeVotes >= InpDynSL_MinExtremeVotesForSemiUnsafeSell) &&
      (unsafeVotes >= InpDynSL_MinUnsafeVotesForSemiUnsafeSell) &&
      (ADX >= InpDynSL_MinADXForSemiUnsafeSell) &&
      (ret12ATR >= InpDynSL_MinRet12ATRForSemiUnsafeSell) &&
      (macdHistATR <= InpDynSL_MaxMACDHistATRForSemiUnsafeSell) &&
      (Dist_to_resistance_ATR <= InpDynSL_MaxDistResATRForSemiUnsafeSell);

   if(semiUnsafeSell)
   {
      reason = StringFormat(
         "SEMI_UNSAFE_SELL->UNSAFE | votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f",
         extremeVotes, unsafeVotes, ADX, ret12ATR, macdHistATR, Dist_to_resistance_ATR
      );
      return true;
   }

   return false;
}

bool ShouldReclassifyLateSellChaseToUnsafe(
   int decision,
   int extremeVotes,
   int unsafeVotes,
   double ADX,
   double MACD_hist,
   double ret12ATR,
   double Dist_to_resistance_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableLateSellChaseFilter)
      return false;

   if(decision != 0) // SELL only
      return false;

   bool lateSellChase =
      (extremeVotes <= InpDynSL_MaxExtremeVotesForLateSellChase) &&
      (unsafeVotes >= InpDynSL_MinUnsafeVotesForLateSellChase) &&
      (ADX <= InpDynSL_MaxADXForLateSellChase) &&
      (ret12ATR >= InpDynSL_MinRet12ATRForLateSellChase) &&
      (Dist_to_resistance_ATR >= InpDynSL_MinDistResATRForLateSellChase) &&
      ((!InpDynSL_RequireMACDHistNegForLateSellChase) || (MACD_hist <= 0.0));

   if(lateSellChase)
   {
      reason = StringFormat(
         "LATE_SELL_CHASE->UNSAFE | votes=%d unsafeVotes=%d ADX=%.2f MACDhist=%.5f ret12ATR=%.2f DistResATR=%.2f",
         extremeVotes, unsafeVotes, ADX, MACD_hist, ret12ATR, Dist_to_resistance_ATR
      );
      return true;
   }

   return false;
}

bool ShouldReclassifyMidReboundBuyToUnsafe(
   int decision,
   int extremeVotes,
   int unsafeVotes,
   double ADX,
   double ret12ATR,
   double macdHistATR,
   double Dist_to_support_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableMidReboundBuyFilter)
      return false;

   if(decision != 2) // doar BUY
      return false;

   bool midReboundBuy =
      (extremeVotes >= InpDynSL_MinVotesForMidReboundBuy) &&
      (unsafeVotes <= InpDynSL_MaxUnsafeVotesForMidReboundBuy) &&
      (ADX <= InpDynSL_MaxADXForMidReboundBuy) &&
      (ret12ATR >= InpDynSL_MinRet12ATRForMidReboundBuy) &&
      (macdHistATR <= InpDynSL_MaxMACDHistATRForMidReboundBuy) &&
      (Dist_to_support_ATR <= InpDynSL_MaxDistSupATRForMidReboundBuy);

   if(midReboundBuy)
   {
      reason = StringFormat(
         "MID_REBOUND_BUY->UNSAFE | votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f macdHistATR=%.2f DistSupATR=%.2f",
         extremeVotes, unsafeVotes, ADX, ret12ATR, macdHistATR, Dist_to_support_ATR
      );
      return true;
   }

   return false;
}


bool ShouldReclassifyWeakReboundBuyToUnsafe(
   int decision,
   int extremeVotes,
   double MACD_hist,
   double ADX,
   double ret12ATR,
   double Dist_to_support_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableWeakReboundBuyFilter)
      return false;

   if(decision != 2) // doar BUY
      return false;

   bool reboundCore =
      (extremeVotes >= InpDynSL_MinExtremeVotesForWeakBuy) &&
      (Dist_to_support_ATR <= InpDynSL_MaxDistSupATRForWeakBuy);

   bool stillRisky =
      (ADX >= InpDynSL_MinADXForWeakBuy) &&
      (ret12ATR >= InpDynSL_MinRet12ATRForWeakBuy);

   bool macdStillWeak =
      (!InpDynSL_RequireMACDHistNegForWeakBuy) || (MACD_hist <= 0.0);

   bool weakReboundBuy = reboundCore && stillRisky && macdStillWeak;

   if(weakReboundBuy)
   {
      reason = StringFormat(
         "WEAK_REBOUND_BUY->UNSAFE | votes=%d ADX=%.2f ret12ATR=%.2f MACDhist=%.5f DistSupATR=%.2f",
         extremeVotes, ADX, ret12ATR, MACD_hist, Dist_to_support_ATR
      );
      return true;
   }

   return false;
}



bool ShouldReclassifyWeakSellToUnsafe(
   int decision,
   int extremeVotes,
   int unsafeVotes,
   double ADX,
   double ret12ATR,
   double Dist_to_resistance_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableWeakSellFilter)
      return false;

   if(decision != 0) // doar SELL
      return false;

   bool weakSell =
      (extremeVotes <= InpDynSL_MaxExtremeVotesForWeakSell) &&
      (unsafeVotes <= InpDynSL_MaxUnsafeVotesForWeakSell) &&
      (ADX <= InpDynSL_MaxADXForWeakSell) &&
      (ret12ATR <= InpDynSL_MaxRet12ATRForWeakSell) &&
      (Dist_to_resistance_ATR >= InpDynSL_MinDistResATRForWeakSell);

   if(weakSell)
   {
      reason = StringFormat(
         "WEAK_SELL->UNSAFE | votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f DistResATR=%.2f",
         extremeVotes, unsafeVotes, ADX, ret12ATR, Dist_to_resistance_ATR
      );
      return true;
   }

   return false;
}



bool ShouldReclassifyOverboughtSellInStrongUptrendToUnsafe(
   int decision,
   int extremeVotes,
   double MACD_hist,
   double ADX,
   double ret12ATR,
   double Dist_to_resistance_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableStrongUptrendSellFilter)
      return false;

   if(decision != 0) // doar SELL
      return false;

   bool overboughtCore =
      (extremeVotes >= InpDynSL_MinExtremeVotesForUptrendSell) &&
      (Dist_to_resistance_ATR <= InpDynSL_MaxDistResATRForUptrendSell);

   bool strongTrend =
      (ADX >= InpDynSL_MinADXForUptrendSell) &&
      (ret12ATR >= InpDynSL_MinRet12ATRForUptrendSell);

   bool macdStillBullish =
      (!InpDynSL_RequireMACDHistPosForUptrendSell) || (MACD_hist > 0.0);

   bool badSell = overboughtCore && strongTrend && macdStillBullish;

   if(badSell)
   {
      reason = StringFormat(
         "OVERBOUGHT_SELL_IN_STRONG_UPTREND->UNSAFE | votes=%d ADX=%.2f ret12ATR=%.2f MACDhist=%.5f DistResATR=%.2f",
         extremeVotes, ADX, ret12ATR, MACD_hist, Dist_to_resistance_ATR
      );
      return true;
   }

   return false;
}


bool ShouldReclassifyFallingKnifeBuyToUnsafe(
   int decision,
   int extremeVotes,
   double MACD_hist,
   double ret12ATR,
   double Dist_to_support_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableFallingKnifeBuyFilter)
      return false;

   if(decision != 2) // doar BUY
      return false;

   bool oversoldCore =
      (extremeVotes >= InpDynSL_MinExtremeVotesForKnifeBuy) &&
      (Dist_to_support_ATR <= InpDynSL_MaxDistSupATRForKnifeBuy) &&
      (ret12ATR >= InpDynSL_MinRet12ATRForKnifeBuy);

   bool macdStillBearish = (!InpDynSL_RequireMACDHistNegForKnifeBuy) || (MACD_hist < 0.0);

   bool fallingKnifeBuy = oversoldCore && macdStillBearish;

   if(fallingKnifeBuy)
   {
      reason = StringFormat(
         "FALLING_KNIFE_BUY->UNSAFE | votes=%d MACDhist=%.5f ret12ATR=%.2f DistSupATR=%.2f",
         extremeVotes, MACD_hist, ret12ATR, Dist_to_support_ATR
      );
      return true;
   }

   return false;
}




bool ShouldReclassifyBadNormalToUnsafe(
   int decision,
   int extremeVotes,
   int unsafeVotes,
   double ADX,
   double ret12ATR,
   double Dist_to_support_ATR,
   double Dist_to_resistance_ATR,
   string &reason
)
{
   reason = "";

   if(!InpDynSL_EnableBadNormalFilter)
      return false;

   //================ BAD NORMAL SELL ================//
   if(decision == 0) // SELL
   {
      bool badNormalSell =
         (extremeVotes >= InpDynSL_MinExtremeVotesForBadSell) &&
         (unsafeVotes >= InpDynSL_MinUnsafeVotesForBadSell) &&
         (
            (ADX >= InpDynSL_MinADXForBadSell) ||
            (ret12ATR >= InpDynSL_MinRet12ATRForBadSell) ||
            (Dist_to_resistance_ATR <= InpDynSL_MaxDistResATRForBadSell)
         );

      if(badNormalSell)
      {
         reason = StringFormat(
            "BAD_NORMAL->UNSAFE SELL | votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f DistResATR=%.2f",
            extremeVotes, unsafeVotes, ADX, ret12ATR, Dist_to_resistance_ATR
         );
         return true;
      }
   }

   //================ BAD NORMAL BUY ================//
   if(decision == 2) // BUY
   {
      bool badNormalBuy =
         (extremeVotes <= InpDynSL_MaxExtremeVotesForBadBuy) &&
         (unsafeVotes >= InpDynSL_MinUnsafeVotesForBadBuy) &&
         (Dist_to_support_ATR >= InpDynSL_MinDistSupATRForBadBuy) &&
         (ret12ATR >= InpDynSL_MinRet12ATRForBadBuy);

      if(badNormalBuy)
      {
         reason = StringFormat(
            "BAD_NORMAL->UNSAFE BUY | votes=%d unsafeVotes=%d DistSupATR=%.2f ret12ATR=%.2f",
            extremeVotes, unsafeVotes, Dist_to_support_ATR, ret12ATR
         );
         return true;
      }
   }

   return false;
}

//-------------dinamic sl
int CountTrue(const bool a, const bool b, const bool c, const bool d)
{
   int count = 0;
   if(a) count++;
   if(b) count++;
   if(c) count++;
   if(d) count++;
   return count;
}


enum DynamicSLSetupType
{
   DYN_SL_NORMAL = 0,
   DYN_SL_NOISY_GOOD = 1,
   DYN_SL_UNSAFE = 2
};

double SafeDiv(double a, double b)
{
   if(MathAbs(b) < 1e-10)
      return 0.0;
   return a / b;
}



DynamicSLSetupType ClassifyDynamicSLSetup(
   int decision,
   double pSell,
   double pHold,
   double pBuy,
   double closePrice,
   double RSI,
   double MACD_hist,
   double ATR,
   double ADX,
   double CCI,
   double Stochastic,
   double Williams_R,
   double Dist_to_support_ATR,
   double Dist_to_resistance_ATR,
   double Ret_3,
   double Ret_12,
   double &chosenProb,
   double &secondProb,
   double &gap,
   double &ret3ATR,
   double &ret12ATR,
   double &macdHistATR,
   string &reason
)
{
   chosenProb = 0.0;
   secondProb = 0.0;
   gap = 0.0;
   ret3ATR = 0.0;
   ret12ATR = 0.0;
   macdHistATR = 0.0;
   reason = "NORMAL";

   if(decision == 2) // BUY
   {
      chosenProb = pBuy;
      secondProb = MathMax(pSell, pHold);
   }
   else if(decision == 0) // SELL
   {
      chosenProb = pSell;
      secondProb = MathMax(pBuy, pHold);
   }
   else
   {
      reason = "HOLD";
      return DYN_SL_NORMAL;
   }

   gap         = chosenProb - secondProb;
   ret3ATR     = MathAbs(SafeDiv(Ret_3, ATR));
   ret12ATR    = MathAbs(SafeDiv(Ret_12, ATR));
   macdHistATR = MathAbs(SafeDiv(MACD_hist, ATR));

   //======================== BUY ========================//
   if(decision == 2)
   {
      // confirmari de extrema / capitulare
      bool voteRSI   = (RSI <= InpDynSL_MaxRSIForBuy);
      bool voteCCI   = (CCI <= InpDynSL_MaxCCIForBuy);
      bool voteStoch = (Stochastic <= InpDynSL_MaxStochForBuy);
      bool voteWPR   = (Williams_R <= InpDynSL_MaxWPRForBuy);

      int extremeVotes = CountTrue(voteRSI, voteCCI, voteStoch, voteWPR);

      // nucleu setup noisy-good
      bool coreProb = (!InpDynSL_UseChosenProbCore) || (chosenProb >= InpDynSL_MinChosenProb);
      bool coreGap  = (!InpDynSL_UseGapCore)        || (gap >= InpDynSL_MinGap);
      bool coreDist = (!InpDynSL_UseDistanceCore)   || (Dist_to_support_ATR <= InpDynSL_MaxDistSupATR_Buy);
      bool coreRet3 = (!InpDynSL_UseRet3Core)       || (ret3ATR >= InpDynSL_MinRet3ATRForNoisy);

      bool noisyGoodBuy =
         coreProb &&
         coreGap &&
         coreDist &&
         coreRet3 &&
         (ADX <= InpDynSL_MaxADXForNoisy) &&
         (ret12ATR <= InpDynSL_MaxRet12ATRForNoisy) &&
         (macdHistATR <= InpDynSL_MaxAbsMACDHistATRNoisy) &&
         (extremeVotes >= InpDynSL_MinExtremeVotes);

      // voturi de pericol / trend inca prea viu
      bool unsafeADX    = (ADX >= InpDynSL_MaxADXForUnsafe);
      bool unsafeRet12  = (ret12ATR >= InpDynSL_MinRet12ATRForUnsafe);
      bool unsafeMACD   = (MACD_hist < 0.0 && macdHistATR >= InpDynSL_MinAbsMACDHistATRUnsafe);
      bool unsafeDist   = (Dist_to_support_ATR > InpDynSL_MaxDistSupATR_Buy * 1.50);

      int unsafeVotes = CountTrue(unsafeADX, unsafeRet12, unsafeMACD, unsafeDist);

      bool relaxUnsafe =
         InpDynSL_RelaxUnsafeByGap &&
         (chosenProb >= InpDynSL_StrongProbOverride) &&
         (gap >= InpDynSL_StrongGapOverride);

      bool unsafeBuy =
         !relaxUnsafe &&
         (extremeVotes >= 1) &&
         (unsafeVotes >= InpDynSL_MinUnsafeVotes);

      string midReboundBuyReason = "";
      if(ShouldReclassifyMidReboundBuyToUnsafe(
            decision,
            extremeVotes,
            unsafeVotes,
            ADX,
            ret12ATR,
            macdHistATR,
            Dist_to_support_ATR,
            midReboundBuyReason))
      {
         if(InpDynSL_LogMidReboundBuyReclassify)
            reason = midReboundBuyReason;
         else
            reason = StringFormat(
               "UNSAFE BUY (mid rebound) | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f macdHistATR=%.2f DistSupATR=%.2f",
               chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret12ATR, macdHistATR, Dist_to_support_ATR
            );

         return DYN_SL_UNSAFE;
      }


      string fallingKnifeReason = "";
      if(ShouldReclassifyFallingKnifeBuyToUnsafe(
            decision,
            extremeVotes,
            MACD_hist,
            ret12ATR,
            Dist_to_support_ATR,
            fallingKnifeReason))
      {
         if(InpDynSL_LogFallingKnifeBuyReclassify)
            reason = fallingKnifeReason;
         else
            reason = StringFormat(
               "UNSAFE BUY (falling knife) | p=%.5f gap=%.5f votes=%d MACDhist=%.5f ret12ATR=%.2f DistSupATR=%.2f",
               chosenProb, gap, extremeVotes, MACD_hist, ret12ATR, Dist_to_support_ATR
            );

         return DYN_SL_UNSAFE;
      }


      string weakReboundBuyReason = "";
      if(ShouldReclassifyWeakReboundBuyToUnsafe(
            decision,
            extremeVotes,
            MACD_hist,
            ADX,
            ret12ATR,
            Dist_to_support_ATR,
            weakReboundBuyReason))
      {
         if(InpDynSL_LogWeakReboundBuyReclassify)
            reason = weakReboundBuyReason;
         else
            reason = StringFormat(
               "UNSAFE BUY (weak rebound) | p=%.5f gap=%.5f votes=%d ADX=%.2f ret12ATR=%.2f MACDhist=%.5f DistSupATR=%.2f",
               chosenProb, gap, extremeVotes, ADX, ret12ATR, MACD_hist, Dist_to_support_ATR
            );

         return DYN_SL_UNSAFE;
      }

      if(unsafeBuy)
      {
         reason = StringFormat(
            "UNSAFE BUY | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret3ATR=%.2f ret12ATR=%.2f macdHistATR=%.2f DistSupATR=%.2f RSI=%.2f CCI=%.2f Stoch=%.2f WPR=%.2f",
            chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret3ATR, ret12ATR, macdHistATR,
            Dist_to_support_ATR, RSI, CCI, Stochastic, Williams_R
         );
         return DYN_SL_UNSAFE;
      }

      if(noisyGoodBuy)
      {
         reason = StringFormat(
            "NOISY_GOOD BUY | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret3ATR=%.2f ret12ATR=%.2f macdHistATR=%.2f DistSupATR=%.2f RSI=%.2f CCI=%.2f Stoch=%.2f WPR=%.2f",
            chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret3ATR, ret12ATR, macdHistATR,
            Dist_to_support_ATR, RSI, CCI, Stochastic, Williams_R
         );
         return DYN_SL_NOISY_GOOD;
      }

      // BAD NORMAL detector for BUY
      string badNormalReason = "";
      if(ShouldReclassifyBadNormalToUnsafe(
            decision,
            extremeVotes,
            unsafeVotes,
            ADX,
            ret12ATR,
            Dist_to_support_ATR,
            Dist_to_resistance_ATR,
            badNormalReason))
      {
         if(InpDynSL_LogBadNormalReclassify)
            reason = badNormalReason;
         else
            reason = StringFormat(
               "UNSAFE BUY (bad normal) | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f DistSupATR=%.2f",
               chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret12ATR, Dist_to_support_ATR
            );

         return DYN_SL_UNSAFE;
      }

      reason = StringFormat(
         "NORMAL BUY | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret3ATR=%.2f ret12ATR=%.2f macdHistATR=%.2f DistSupATR=%.2f",
         chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret3ATR, ret12ATR, macdHistATR, Dist_to_support_ATR
      );
      return DYN_SL_NORMAL;
   }

   //======================== SELL ========================//
   if(decision == 0)
   {
      // confirmari de extrema / epuizare sus
      bool voteRSI   = (RSI >= InpDynSL_MinRSIForSell);
      bool voteCCI   = (CCI >= InpDynSL_MinCCIForSell);
      bool voteStoch = (Stochastic >= InpDynSL_MinStochForSell);
      bool voteWPR   = (Williams_R >= InpDynSL_MinWPRForSell);

      int extremeVotes = CountTrue(voteRSI, voteCCI, voteStoch, voteWPR);

      // nucleu setup noisy-good
      bool coreProb = (!InpDynSL_UseChosenProbCore) || (chosenProb >= InpDynSL_MinChosenProb);
      bool coreGap  = (!InpDynSL_UseGapCore)        || (gap >= InpDynSL_MinGap);
      bool coreDist = (!InpDynSL_UseDistanceCore)   || (Dist_to_resistance_ATR <= InpDynSL_MaxDistResATR_Sell);
      bool coreRet3 = (!InpDynSL_UseRet3Core)       || (ret3ATR >= InpDynSL_MinRet3ATRForNoisy);

      bool noisyGoodSell =
         coreProb &&
         coreGap &&
         coreDist &&
         coreRet3 &&
         (ADX <= InpDynSL_MaxADXForNoisy) &&
         (ret12ATR <= InpDynSL_MaxRet12ATRForNoisy) &&
         (macdHistATR <= InpDynSL_MaxAbsMACDHistATRNoisy) &&
         (extremeVotes >= InpDynSL_MinExtremeVotes);

      // voturi de pericol / trend inca prea viu sus
      bool unsafeADX    = (ADX >= InpDynSL_MaxADXForUnsafe);
      bool unsafeRet12  = (ret12ATR >= InpDynSL_MinRet12ATRForUnsafe);
      bool unsafeMACD   = (MACD_hist > 0.0 && macdHistATR >= InpDynSL_MinAbsMACDHistATRUnsafe);
      bool unsafeDist   = (Dist_to_resistance_ATR > InpDynSL_MaxDistResATR_Sell * 1.50);

      int unsafeVotes = CountTrue(unsafeADX, unsafeRet12, unsafeMACD, unsafeDist);

      bool relaxUnsafe =
         InpDynSL_RelaxUnsafeByGap &&
         (chosenProb >= InpDynSL_StrongProbOverride) &&
         (gap >= InpDynSL_StrongGapOverride);

      bool unsafeSell =
         !relaxUnsafe &&
         (extremeVotes >= 1) &&
         (unsafeVotes >= InpDynSL_MinUnsafeVotes);


      string lateSellChaseReason = "";
      if(ShouldReclassifyLateSellChaseToUnsafe(
            decision,
            extremeVotes,
            unsafeVotes,
            ADX,
            MACD_hist,
            ret12ATR,
            Dist_to_resistance_ATR,
            lateSellChaseReason))
      {
         if(InpDynSL_LogLateSellChaseReclassify)
            reason = lateSellChaseReason;
         else
            reason = StringFormat(
               "UNSAFE SELL (late chase) | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f MACDhist=%.5f ret12ATR=%.2f DistResATR=%.2f",
               chosenProb, gap, extremeVotes, unsafeVotes, ADX, MACD_hist, ret12ATR, Dist_to_resistance_ATR
            );

         return DYN_SL_UNSAFE;
      }

      string localOverboughtSellReason = "";
      if(ShouldReclassifyLocalOverboughtSellToUnsafe(
            decision,
            extremeVotes,
            unsafeVotes,
            ADX,
            ret12ATR,
            macdHistATR,
            Dist_to_resistance_ATR,
            localOverboughtSellReason))
      {
         if(InpDynSL_LogLocalOverboughtSellReclassify)
            reason = localOverboughtSellReason;
         else
            reason = StringFormat(
               "UNSAFE SELL (local overbought) | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f",
               chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret12ATR, macdHistATR, Dist_to_resistance_ATR
            );

         return DYN_SL_UNSAFE;
      }

      string semiUnsafeSellReason = "";
      if(ShouldReclassifySemiUnsafeSellToUnsafe(
            decision,
            extremeVotes,
            unsafeVotes,
            ADX,
            ret12ATR,
            macdHistATR,
            Dist_to_resistance_ATR,
            semiUnsafeSellReason))
      {
         if(InpDynSL_LogSemiUnsafeSellReclassify)
            reason = semiUnsafeSellReason;
         else
            reason = StringFormat(
               "UNSAFE SELL (semi-unsafe) | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f",
               chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret12ATR, macdHistATR, Dist_to_resistance_ATR
            );

         return DYN_SL_UNSAFE;
      }



      string localFadeSellWeakReason = "";
      if(ShouldReclassifyLocalFadeSellWeakToUnsafe(
            decision,
            extremeVotes,
            unsafeVotes,
            ADX,
            CCI,
            Williams_R,
            ret12ATR,
            macdHistATR,
            Dist_to_resistance_ATR,
            localFadeSellWeakReason))
      {
         if(InpDynSL_LogLocalFadeSellWeakReclassify)
            reason = localFadeSellWeakReason;
         else
            reason = StringFormat(
               "UNSAFE SELL (local fade weak) | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f CCI=%.2f WPR=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f",
               chosenProb, gap, extremeVotes, unsafeVotes, ADX, CCI, Williams_R, ret12ATR, macdHistATR, Dist_to_resistance_ATR
            );
      
         return DYN_SL_UNSAFE;
      }




      string strongUptrendSellReason = "";
      if(ShouldReclassifyOverboughtSellInStrongUptrendToUnsafe(
            decision,
            extremeVotes,
            MACD_hist,
            ADX,
            ret12ATR,
            Dist_to_resistance_ATR,
            strongUptrendSellReason))
      {
         if(InpDynSL_LogStrongUptrendSellReclassify)
            reason = strongUptrendSellReason;
         else
            reason = StringFormat(
               "UNSAFE SELL (strong uptrend) | p=%.5f gap=%.5f votes=%d ADX=%.2f ret12ATR=%.2f MACDhist=%.5f DistResATR=%.2f",
               chosenProb, gap, extremeVotes, ADX, ret12ATR, MACD_hist, Dist_to_resistance_ATR
            );

         return DYN_SL_UNSAFE;
      }

      string weakSellReason = "";
      if(ShouldReclassifyWeakSellToUnsafe(
            decision,
            extremeVotes,
            unsafeVotes,
            ADX,
            ret12ATR,
            Dist_to_resistance_ATR,
            weakSellReason))
      {
         if(InpDynSL_LogWeakSellReclassify)
            reason = weakSellReason;
         else
            reason = StringFormat(
               "UNSAFE SELL (weak setup) | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f DistResATR=%.2f",
               chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret12ATR, Dist_to_resistance_ATR
            );

         return DYN_SL_UNSAFE;
      }

      if(unsafeSell)
      {
         reason = StringFormat(
            "UNSAFE SELL | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret3ATR=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f RSI=%.2f CCI=%.2f Stoch=%.2f WPR=%.2f",
            chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret3ATR, ret12ATR, macdHistATR,
            Dist_to_resistance_ATR, RSI, CCI, Stochastic, Williams_R
         );
         return DYN_SL_UNSAFE;
      }

      if(noisyGoodSell)
      {
         reason = StringFormat(
            "NOISY_GOOD SELL | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret3ATR=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f RSI=%.2f CCI=%.2f Stoch=%.2f WPR=%.2f",
            chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret3ATR, ret12ATR, macdHistATR,
            Dist_to_resistance_ATR, RSI, CCI, Stochastic, Williams_R
         );
         return DYN_SL_NOISY_GOOD;
      }

      // BAD NORMAL detector for SELL
      string badNormalReason = "";
      if(ShouldReclassifyBadNormalToUnsafe(
            decision,
            extremeVotes,
            unsafeVotes,
            ADX,
            ret12ATR,
            Dist_to_support_ATR,
            Dist_to_resistance_ATR,
            badNormalReason))
      {
         if(InpDynSL_LogBadNormalReclassify)
            reason = badNormalReason;
         else
            reason = StringFormat(
               "UNSAFE SELL (bad normal) | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret12ATR=%.2f DistResATR=%.2f",
               chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret12ATR, Dist_to_resistance_ATR
            );

         return DYN_SL_UNSAFE;
      }

      reason = StringFormat(
         "NORMAL SELL | p=%.5f gap=%.5f votes=%d unsafeVotes=%d ADX=%.2f ret3ATR=%.2f ret12ATR=%.2f macdHistATR=%.2f DistResATR=%.2f",
         chosenProb, gap, extremeVotes, unsafeVotes, ADX, ret3ATR, ret12ATR, macdHistATR, Dist_to_resistance_ATR
      );
      return DYN_SL_NORMAL;
   }
   return DYN_SL_NORMAL;
}

double ResolveDynamicSLPips(
   DynamicSLSetupType setupType
)
{
   if(!InpUseDynamicSL)
      return InpStopLossPips;

   if(setupType == DYN_SL_NOISY_GOOD)
      return InpDynamicSL_BasePips * InpDynamicSL_NoisyMultiplier;

   if(setupType == DYN_SL_UNSAFE)
      return InpDynamicSL_BasePips * InpDynamicSL_UnsafeMultiplier;

   return InpDynamicSL_BasePips * InpDynamicSL_NormalMultiplier;
}


//=======================



bool PassTrendStrengthFilter(
   int decision,
   double ADX,
   double MACD_hist,
   double Ret_3,
   double Ret_12,
   string &reason
)
{
   reason = "TrendStrength: pass";

   if(!InpUseTrendStrengthFilter)
   {
      reason = "TrendStrength: disabled";
      return true;
   }

   // SELL blocked if uptrend still strong
   if(decision == 0)
   {
      if(ADX >= InpTrendADXMin && MACD_hist > 0.0 && Ret_12 >= InpTrendRet12Min)
      {
         reason = StringFormat(
            "TrendStrength SELL blocked | ADX=%.2f MACD_hist=%.5f Ret12=%.5f",
            ADX, MACD_hist, Ret_12
         );
         return false;
      }
   }

   // BUY blocked if downtrend still strong
   if(decision == 2)
   {
      if(ADX >= InpTrendADXMin && MACD_hist < 0.0 && Ret_12 <= -InpTrendRet12Min)
      {
         reason = StringFormat(
            "TrendStrength BUY blocked | ADX=%.2f MACD_hist=%.5f Ret12=%.5f",
            ADX, MACD_hist, Ret_12
         );
         return false;
      }
   }

   return true;
}


bool PassExhaustionFilter(
   int decision,
   double Stochastic,
   double Williams_R,
   double CCI,
   double MACD_hist,
   string &reason
)
{
   reason = "Exhaustion: pass";

   if(!InpUseExhaustionFilter)
   {
      reason = "Exhaustion: disabled";
      return true;
   }

   // SELL blocked if market still looks too strong up
   if(decision == 0)
   {
      bool stillStrongUp =
         (Stochastic >= InpExhaustionMaxStochSell) &&
         (Williams_R >= InpExhaustionMaxWPRSell) &&
         (CCI > 100.0) &&
         (MACD_hist > 0.0);

      if(stillStrongUp)
      {
         reason = StringFormat(
            "Exhaustion SELL blocked | Stoch=%.2f WPR=%.2f CCI=%.2f MACD_hist=%.5f",
            Stochastic, Williams_R, CCI, MACD_hist
         );
         return false;
      }
   }

   // BUY blocked if market still looks too weak down
   if(decision == 2)
   {
      bool stillStrongDown =
         (Stochastic <= InpExhaustionMinStochBuy) &&
         (Williams_R <= InpExhaustionMinWPRBuy) &&
         (CCI < -100.0) &&
         (MACD_hist < 0.0);

      if(stillStrongDown)
      {
         reason = StringFormat(
            "Exhaustion BUY blocked | Stoch=%.2f WPR=%.2f CCI=%.2f MACD_hist=%.5f",
            Stochastic, Williams_R, CCI, MACD_hist
         );
         return false;
      }
   }

   return true;
}

bool PassEntryTimingFilter(
   int decision,
   double Dist_to_support_ATR,
   double Dist_to_resistance_ATR,
   double Ret_3,
   double ATR,
   string &reason
)
{
   reason = "EntryTiming: pass";

   if(!InpUseEntryTimingFilter)
   {
      reason = "EntryTiming: disabled";
      return true;
   }

   double absRet3 = MathAbs(Ret_3);
   double oversizedMove = InpMaxATRMultiplierRet3 * ATR;

   // SELL: avoid selling too far from resistance or after oversized move
   if(decision == 0)
   {
      if(Dist_to_resistance_ATR > InpMaxDistResATRForSell)
      {
         reason = StringFormat(
            "EntryTiming SELL blocked | DistResATR=%.5f > %.5f",
            Dist_to_resistance_ATR, InpMaxDistResATRForSell
         );
         return false;
      }

      if(absRet3 > oversizedMove)
      {
         reason = StringFormat(
            "EntryTiming SELL blocked | abs(Ret3)=%.5f > %.5f",
            absRet3, oversizedMove
         );
         return false;
      }
   }

   // BUY: avoid buying too far from support or after oversized move
   if(decision == 2)
   {
      if(Dist_to_support_ATR > InpMaxDistSupATRForBuy)
      {
         reason = StringFormat(
            "EntryTiming BUY blocked | DistSupATR=%.5f > %.5f",
            Dist_to_support_ATR, InpMaxDistSupATRForBuy
         );
         return false;
      }

      if(absRet3 > oversizedMove)
      {
         reason = StringFormat(
            "EntryTiming BUY blocked | abs(Ret3)=%.5f > %.5f",
            absRet3, oversizedMove
         );
         return false;
      }
   }

   return true;
}


//------------------------------------------------------------------//
bool HasOpenPositionOnSymbol()
{
   for(int i = PositionsTotal() - 1; i >= 0; --i)
   {
      ulong ticket = PositionGetTicket(i);
      if(ticket == 0)
         continue;

      if(PositionSelectByTicket(ticket))
      {
         string sym = PositionGetString(POSITION_SYMBOL);
         long   mag = PositionGetInteger(POSITION_MAGIC);
         if(sym == _Symbol && mag == InpMagicNumber)
            return true;
      }
   }
   return false;
}
//------------------------------------------------------------------//
bool CopyOneBufferValue(const int handle, const int bufferIndex, const int shift, double &outValue)
{
   if(handle == INVALID_HANDLE)
      return false;

   double arr[];
   ArraySetAsSeries(arr, true);

   if(CopyBuffer(handle, bufferIndex, shift, 1, arr) < 1)
      return false;

   outValue = arr[0];
   return true;
}
//------------------------------------------------------------------//
bool GetClosePrice(const int shift, double &value)
{
   value = iClose(_Symbol, PERIOD_M5, shift);
   return (value != 0.0);
}
//------------------------------------------------------------------//
bool BuildFeatureVector(
   double &f[],
   double &RSI,
   double &MACD,
   double &MACD_signal,
   double &MACD_hist,
   double &EMA,
   double &ATR,
   double &Volume,
   double &ADX,
   double &CCI,
   double &Stochastic,
   double &Momentum,
   double &Williams_R,
   double &Bollinger_upper,
   double &Bollinger_middle,
   double &Bollinger_lower,
   double &SR_support,
   double &SR_resistance,
   double &Dist_to_support_ATR,
   double &Dist_to_resistance_ATR,
   double &Ret_1,
   double &Ret_3,
   double &Ret_12
)
{
   const int shift = 1; // last closed M5 candle

   RSI = EMPTY_VALUE;
   MACD = EMPTY_VALUE;
   MACD_signal = EMPTY_VALUE;
   MACD_hist = EMPTY_VALUE;
   EMA = EMPTY_VALUE;
   ATR = EMPTY_VALUE;
   Volume = EMPTY_VALUE;
   ADX = EMPTY_VALUE;
   CCI = EMPTY_VALUE;
   Stochastic = EMPTY_VALUE;
   Momentum = EMPTY_VALUE;
   Williams_R = EMPTY_VALUE;
   Bollinger_upper = EMPTY_VALUE;
   Bollinger_middle = EMPTY_VALUE;
   Bollinger_lower = EMPTY_VALUE;
   SR_support = EMPTY_VALUE;
   SR_resistance = EMPTY_VALUE;
   Dist_to_support_ATR = EMPTY_VALUE;
   Dist_to_resistance_ATR = EMPTY_VALUE;
   Ret_1 = EMPTY_VALUE;
   Ret_3 = EMPTY_VALUE;
   Ret_12 = EMPTY_VALUE;

   if(!CopyOneBufferValue(hRSI,      0, shift, RSI))              return false;
   if(!CopyOneBufferValue(hEMA,      0, shift, EMA))              return false;
   if(!CopyOneBufferValue(hATR,      0, shift, ATR))              return false;
   if(!CopyOneBufferValue(hADX,      0, shift, ADX))              return false;
   if(!CopyOneBufferValue(hCCI,      0, shift, CCI))              return false;
   if(!CopyOneBufferValue(hStoch,    0, shift, Stochastic))       return false;
   if(!CopyOneBufferValue(hMomentum, 0, shift, Momentum))         return false;
   if(!CopyOneBufferValue(hWPR,      0, shift, Williams_R))       return false;
   if(!CopyOneBufferValue(hBands,    0, shift, Bollinger_upper))  return false;
   if(!CopyOneBufferValue(hBands,    1, shift, Bollinger_lower))  return false;
   if(!CopyOneBufferValue(hBands,    2, shift, Bollinger_middle)) return false;

   double macdMain[], macdSignal[];
   ArraySetAsSeries(macdMain, true);
   ArraySetAsSeries(macdSignal, true);

   if(CopyBuffer(hMACD, 0, shift, 1, macdMain) < 1) return false;
   if(CopyBuffer(hMACD, 1, shift, 1, macdSignal) < 1) return false;

   MACD        = macdMain[0];
   MACD_signal = macdSignal[0];
   MACD_hist   = MACD - MACD_signal;

   Volume = (double)iVolume(_Symbol, PERIOD_M5, shift);

   SR_support = DBL_MAX;
   SR_resistance = -DBL_MAX;

   for(int i = shift; i < shift + InpSRLookbackBars; i++)
   {
      double lo = iLow(_Symbol, PERIOD_M5, i);
      double hi = iHigh(_Symbol, PERIOD_M5, i);

      if(lo != 0.0 && lo < SR_support)
         SR_support = lo;
      if(hi != 0.0 && hi > SR_resistance)
         SR_resistance = hi;
   }

   if(SR_support == DBL_MAX || SR_resistance == -DBL_MAX)
      return false;

   double close1, close2, close4, close13;
   if(!GetClosePrice(1, close1))   return false;
   if(!GetClosePrice(2, close2))   return false;
   if(!GetClosePrice(4, close4))   return false;
   if(!GetClosePrice(13, close13)) return false;

   if(ATR > 0.0)
   {
      Dist_to_support_ATR    = (close1 - SR_support) / ATR;
      Dist_to_resistance_ATR = (SR_resistance - close1) / ATR;
   }

   Ret_1  = close1 - close2;
   Ret_3  = close1 - close4;
   Ret_12 = close1 - close13;

   M5_BuildFeatureVectorFromServerStyle(
      RSI,
      MACD,
      MACD_signal,
      MACD_hist,
      EMA,
      ATR,
      Volume,
      ADX,
      CCI,
      Stochastic,
      Momentum,
      Williams_R,
      Bollinger_upper,
      Bollinger_middle,
      Bollinger_lower,
      SR_support,
      SR_resistance,
      Dist_to_support_ATR,
      Dist_to_resistance_ATR,
      Ret_1,
      Ret_3,
      Ret_12,
      f
   );

   M5_ApplyMedians(f);
   return true;
}

void PrintMLInputs(
   int decision,
   double pSell,
   double pHold,
   double pBuy,
   double regPred,
   double RSI,
   double MACD,
   double MACD_signal,
   double MACD_hist,
   double EMA,
   double ATR,
   double Volume,
   double ADX,
   double CCI,
   double Stochastic,
   double Momentum,
   double Williams_R,
   double Bollinger_upper,
   double Bollinger_middle,
   double Bollinger_lower,
   double SR_support,
   double SR_resistance,
   double Dist_to_support_ATR,
   double Dist_to_resistance_ATR,
   double Ret_1,
   double Ret_3,
   double Ret_12
)
{
   string decisionText = "HOLD";
   if(decision == 0) decisionText = "SELL";
   if(decision == 2) decisionText = "BUY";

   PrintFormat(
      "ML INPUTS | decision=%s | pSell=%.5f pHold=%.5f pBuy=%.5f reg=%.5f | "
      "RSI=%.5f MACD=%.5f MACDsig=%.5f MACDhist=%.5f EMA=%.5f ATR=%.5f Vol=%.0f ADX=%.5f CCI=%.5f Stoch=%.5f Mom=%.5f WPR=%.5f | "
      "BBup=%.5f BBmid=%.5f BBlow=%.5f | "
      "SRsup=%.5f SRres=%.5f DistSupATR=%.5f DistResATR=%.5f | "
      "Ret1=%.5f Ret3=%.5f Ret12=%.5f",
      decisionText,
      pSell, pHold, pBuy, regPred,
      RSI, MACD, MACD_signal, MACD_hist, EMA, ATR, Volume, ADX, CCI, Stochastic, Momentum, Williams_R,
      Bollinger_upper, Bollinger_middle, Bollinger_lower,
      SR_support, SR_resistance, Dist_to_support_ATR, Dist_to_resistance_ATR,
      Ret_1, Ret_3, Ret_12
   );
}

//------------------------------------------------------------------//
double NormalizeLotsToSymbol(double lots)
{
   double minLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double stepLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);

   lots = MathMax(minLot, MathMin(maxLot, lots));

   if(stepLot > 0.0)
      lots = MathFloor(lots / stepLot) * stepLot;

   int volDigits = 2;
   if(stepLot == 1.0) volDigits = 0;
   else if(stepLot == 0.1) volDigits = 1;
   else if(stepLot == 0.01) volDigits = 2;
   else if(stepLot == 0.001) volDigits = 3;

   return NormalizeDouble(lots, volDigits);
}
//------------------------------------------------------------------//
double FindTakeProfitPriceByMoney(ENUM_ORDER_TYPE orderType, double lots, double entryPrice, double targetMoney)
{
   if(targetMoney <= 0.0)
      return 0.0;

   double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   if(tickSize <= 0.0)
      tickSize = _Point;

   double low = entryPrice;
   double high = entryPrice;

   // Expand search interval until profit exceeds target
   for(int i = 0; i < 200; i++)
   {
      double probe = 0.0;
      if(orderType == ORDER_TYPE_BUY)
      {
         high += tickSize * 50.0;
         probe = high;
      }
      else
      {
         low -= tickSize * 50.0;
         probe = low;
      }

      double profit = 0.0;
      if(OrderCalcProfit(orderType, _Symbol, lots, entryPrice, probe, profit))
      {
         if(profit >= targetMoney)
            break;
      }
   }

   // Binary search
   double left, right;
   if(orderType == ORDER_TYPE_BUY)
   {
      left  = entryPrice;
      right = high;
   }
   else
   {
      left  = low;
      right = entryPrice;
   }

   for(int i = 0; i < 60; i++)
   {
      double mid = 0.5 * (left + right);
      double profit = 0.0;

      if(!OrderCalcProfit(orderType, _Symbol, lots, entryPrice, mid, profit))
         break;

      if(orderType == ORDER_TYPE_BUY)
      {
         if(profit >= targetMoney) right = mid;
         else                      left  = mid;
      }
      else
      {
         if(profit >= targetMoney) left  = mid;
         else                      right = mid;
      }
   }

   double result = (orderType == ORDER_TYPE_BUY) ? right : left;
   return NormalizeDouble(result, _Digits);
}


bool PassesMLConfidenceFilter(
   int decision,
   double pSell,
   double pHold,
   double pBuy,
   double &chosenProb,
   double &secondProb,
   double &decisionGap,
   string &reason
)
{
   chosenProb = 0.0;
   secondProb = 0.0;
   decisionGap = 0.0;
   reason = "";

   // decision assumed: 0=SELL, 1=HOLD, 2=BUY
   if(decision == 2) // BUY
   {
      chosenProb = pBuy;
      secondProb = MathMax(pSell, pHold);
      decisionGap = chosenProb - secondProb;

      if(chosenProb < InpMinBuyProb)
      {
         reason = StringFormat("BUY rejected: pBuy=%.5f < InpMinBuyProb=%.5f",
                               chosenProb, InpMinBuyProb);
         return false;
      }

      if(decisionGap < InpMinDecisionGap)
      {
         reason = StringFormat("BUY rejected: gap=%.5f < InpMinDecisionGap=%.5f",
                               decisionGap, InpMinDecisionGap);
         return false;
      }

      reason = StringFormat("BUY accepted: pBuy=%.5f gap=%.5f", chosenProb, decisionGap);
      return true;
   }
   else if(decision == 0) // SELL
   {
      chosenProb = pSell;
      secondProb = MathMax(pBuy, pHold);
      decisionGap = chosenProb - secondProb;

      if(chosenProb < InpMinSellProb)
      {
         reason = StringFormat("SELL rejected: pSell=%.5f < InpMinSellProb=%.5f",
                               chosenProb, InpMinSellProb);
         return false;
      }

      if(decisionGap < InpMinDecisionGap)
      {
         reason = StringFormat("SELL rejected: gap=%.5f < InpMinDecisionGap=%.5f",
                               decisionGap, InpMinDecisionGap);
         return false;
      }

      reason = StringFormat("SELL accepted: pSell=%.5f gap=%.5f", chosenProb, decisionGap);
      return true;
   }

   reason = "HOLD decision";
   return false;
}



//------------------------------------------------------------------//
bool OpenTradeFromDecision(
   int decision,
   double pSell,
   double pHold,
   double pBuy,
   double regPred,
   double RSI,
   double MACD_hist,
   double ATR,
   double ADX,
   double CCI,
   double Stochastic,
   double Williams_R,
   double Dist_to_support_ATR,
   double Dist_to_resistance_ATR,
   double Ret_3,
   double Ret_12
)
{
   if(InpOnlyOnePosition && HasOpenPositionOnSymbol())
   {
      Print("ML skip: already open position on symbol.");
      return false;
   }

   double lots = NormalizeLotsToSymbol(InpLots);
   if(lots <= 0.0)
   {
      Print("Invalid lots after normalization.");
      return false;
   }

   double pip = PipSize();
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   if(ask <= 0.0 || bid <= 0.0)
   {
      Print("Invalid market prices.");
      return false;
   }

   double chosenProb = 0.0;
   double secondProb = 0.0;
   double gap = 0.0;
   double ret3ATR = 0.0;
   double ret12ATR = 0.0;
   double macdHistATR = 0.0;
   string dynReason = "";
   double closePrice = iClose(_Symbol, PERIOD_M5, 1);
   //double EMA = iMA(_Symbol, PERIOD_M5, 20, 0, MODE_EMA, PRICE_CLOSE, 1);

   DynamicSLSetupType setupType = ClassifyDynamicSLSetup(
   decision,
   pSell,
   pHold,
   pBuy,
   closePrice,
   RSI,
   MACD_hist,
   ATR,
   ADX,
   CCI,
   Stochastic,
   Williams_R,
   Dist_to_support_ATR,
   Dist_to_resistance_ATR,
   Ret_3,
   Ret_12,
   chosenProb,
   secondProb,
   gap,
   ret3ATR,
   ret12ATR,
   macdHistATR,
   dynReason
);

   if(InpLogDynamicSLDetails)
      Print("DynamicSL classify | ", dynReason);

   if(InpUseDynamicSL && InpSkipUnsafeDynamicSLTrades && setupType == DYN_SL_UNSAFE)
   {
      Print("DynamicSL skip trade: setup classified as UNSAFE.");
      return false;
   }

   double finalSLPips = ResolveDynamicSLPips(setupType);

   trade.SetExpertMagicNumber(InpMagicNumber);
   trade.SetDeviationInPoints(InpDeviationPoints);

   bool ok = false;

   if(decision == 2 && InpAllowBuy)
   {
      double entry = ask;
      double sl    = NormalizeDouble(entry - finalSLPips * pip, _Digits);
      double tp    = FindTakeProfitPriceByMoney(ORDER_TYPE_BUY, lots, entry, InpTakeProfitMoney);

      PrintFormat("ML BUY | pSell=%.5f pHold=%.5f pBuy=%.5f reg=%.5f | setupType=%d | slPips=%.2f | entry=%.5f sl=%.5f tp=%.5f",
                  pSell, pHold, pBuy, regPred, (int)setupType, finalSLPips, entry, sl, tp);

      ok = trade.Buy(lots, _Symbol, 0.0, sl, tp, "ML_M5_TEST_BUY");
      if(!ok)
         PrintFormat("BUY failed. Retcode=%d | %s", trade.ResultRetcode(), trade.ResultRetcodeDescription());
   }
   else if(decision == 0 && InpAllowSell)
   {
      double entry = bid;
      double sl    = NormalizeDouble(entry + finalSLPips * pip, _Digits);
      double tp    = FindTakeProfitPriceByMoney(ORDER_TYPE_SELL, lots, entry, InpTakeProfitMoney);

      PrintFormat("ML SELL | pSell=%.5f pHold=%.5f pBuy=%.5f reg=%.5f | setupType=%d | slPips=%.2f | entry=%.5f sl=%.5f tp=%.5f",
                  pSell, pHold, pBuy, regPred, (int)setupType, finalSLPips, entry, sl, tp);

      ok = trade.Sell(lots, _Symbol, 0.0, sl, tp, "ML_M5_TEST_SELL");
      if(!ok)
         PrintFormat("SELL failed. Retcode=%d | %s", trade.ResultRetcode(), trade.ResultRetcodeDescription());
   }
   else
   {
      PrintFormat("ML HOLD/SKIP | decision=%d | pSell=%.5f pHold=%.5f pBuy=%.5f reg=%.5f",
                  decision, pSell, pHold, pBuy, regPred);
   }

   return ok;
}

//========================== MT5 FUNCTIONS ===========================//
int OnInit()
{
   // We attach this EA on M5 chart
   if(_Period != PERIOD_M5)
      Print("Warning: EA is intended for M5 chart.");

   hRSI      = iRSI(_Symbol, PERIOD_M5, 14, PRICE_CLOSE);
   hMACD     = iMACD(_Symbol, PERIOD_M5, 12, 26, 9, PRICE_CLOSE);
   hEMA      = iMA(_Symbol, PERIOD_M5, 20, 0, MODE_EMA, PRICE_CLOSE);
   hATR      = iATR(_Symbol, PERIOD_M5, 14);
   hADX      = iADX(_Symbol, PERIOD_M5, 14);
   hCCI      = iCCI(_Symbol, PERIOD_M5, 14, PRICE_TYPICAL);
   hStoch    = iStochastic(_Symbol, PERIOD_M5, 14, 3, 3, MODE_SMA, STO_LOWHIGH);
   hMomentum = iMomentum(_Symbol, PERIOD_M5, 14, PRICE_CLOSE);
   hWPR      = iWPR(_Symbol, PERIOD_M5, 14);
   hBands    = iBands(_Symbol, PERIOD_M5, 20, 0, 2.0, PRICE_CLOSE);

   if(hRSI == INVALID_HANDLE || hMACD == INVALID_HANDLE || hEMA == INVALID_HANDLE ||
      hATR == INVALID_HANDLE || hADX == INVALID_HANDLE || hCCI == INVALID_HANDLE ||
      hStoch == INVALID_HANDLE || hMomentum == INVALID_HANDLE || hWPR == INVALID_HANDLE ||
      hBands == INVALID_HANDLE)
   {
      Print("Failed to create one or more indicator handles.");
      return INIT_FAILED;
   }

   Print("EA_ML_M5_Test initialized.");
   return INIT_SUCCEEDED;
}
//------------------------------------------------------------------//
void OnDeinit(const int reason)
{
   if(hRSI      != INVALID_HANDLE) IndicatorRelease(hRSI);
   if(hMACD     != INVALID_HANDLE) IndicatorRelease(hMACD);
   if(hEMA      != INVALID_HANDLE) IndicatorRelease(hEMA);
   if(hATR      != INVALID_HANDLE) IndicatorRelease(hATR);
   if(hADX      != INVALID_HANDLE) IndicatorRelease(hADX);
   if(hCCI      != INVALID_HANDLE) IndicatorRelease(hCCI);
   if(hStoch    != INVALID_HANDLE) IndicatorRelease(hStoch);
   if(hMomentum != INVALID_HANDLE) IndicatorRelease(hMomentum);
   if(hWPR      != INVALID_HANDLE) IndicatorRelease(hWPR);
   if(hBands    != INVALID_HANDLE) IndicatorRelease(hBands);
}
//------------------------------------------------------------------//
void OnTick()
{
   if(!IsNewBar())
      return;

   double f[];

   double RSI, MACD, MACD_signal, MACD_hist, EMA, ATR, Volume, ADX, CCI;
   double Stochastic, Momentum, Williams_R;
   double Bollinger_upper, Bollinger_middle, Bollinger_lower;
   double SR_support, SR_resistance;
   double Dist_to_support_ATR, Dist_to_resistance_ATR;
   double Ret_1, Ret_3, Ret_12;

   if(!BuildFeatureVector(
      f,
      RSI,
      MACD,
      MACD_signal,
      MACD_hist,
      EMA,
      ATR,
      Volume,
      ADX,
      CCI,
      Stochastic,
      Momentum,
      Williams_R,
      Bollinger_upper,
      Bollinger_middle,
      Bollinger_lower,
      SR_support,
      SR_resistance,
      Dist_to_support_ATR,
      Dist_to_resistance_ATR,
      Ret_1,
      Ret_3,
      Ret_12
   ))
   {
      Print("Failed to build feature vector.");
      return;
   }

   double pSell = 0.0, pHold = 0.0, pBuy = 0.0;
   int decision = 1;
   M5_ClassifierPredict(f, pSell, pHold, pBuy, decision);

   double regPred = 0.0;
   if(InpUseRegressorLog)
      regPred = M5_RegressorPredict(f);

   // AICI printezi mereu, indiferent daca e BUY / SELL / HOLD
   PrintMLInputs(
      decision,
      pSell,
      pHold,
      pBuy,
      regPred,
      RSI,
      MACD,
      MACD_signal,
      MACD_hist,
      EMA,
      ATR,
      Volume,
      ADX,
      CCI,
      Stochastic,
      Momentum,
      Williams_R,
      Bollinger_upper,
      Bollinger_middle,
      Bollinger_lower,
      SR_support,
      SR_resistance,
      Dist_to_support_ATR,
      Dist_to_resistance_ATR,
      Ret_1,
      Ret_3,
      Ret_12
   );

   if(decision == 1)
   {
      PrintFormat("ML HOLD/SKIP | decision=%d | pSell=%.5f pHold=%.5f pBuy=%.5f reg=%.5f",
                  decision, pSell, pHold, pBuy, regPred);
      return;
   }

   if(InpUseConfidenceFilter)
   {
      double chosenProb = 0.0;
      double secondProb = 0.0;
      double decisionGap = 0.0;
      string reason = "";

      bool pass = PassesMLConfidenceFilter(
         decision,
         pSell,
         pHold,
         pBuy,
         chosenProb,
         secondProb,
         decisionGap,
         reason
      );

      if(InpLogConfidenceDetails)
      {
         PrintFormat("ML confidence check | decision=%d | chosen=%.5f second=%.5f gap=%.5f | %s",
                     decision, chosenProb, secondProb, decisionGap, reason);
      }

      if(!pass)
         return;
   }


   string filterReason = "";

   // Filter 1
   if(!PassTrendStrengthFilter(
         decision,
         ADX,
         MACD_hist,
         Ret_3,
         Ret_12,
         filterReason))
   {
      Print(filterReason);
      return;
   }

   // Filter 2
   if(!PassExhaustionFilter(
         decision,
         Stochastic,
         Williams_R,
         CCI,
         MACD_hist,
         filterReason))
   {
      Print(filterReason);
      return;
   }

   // Filter 3
   if(!PassEntryTimingFilter(
         decision,
         Dist_to_support_ATR,
         Dist_to_resistance_ATR,
         Ret_3,
         ATR,
         filterReason))
   {
      Print(filterReason);
      return;
   }


  OpenTradeFromDecision(
   decision,
   pSell,
   pHold,
   pBuy,
   regPred,
   RSI,
   MACD_hist,
   ATR,
   ADX,
   CCI,
   Stochastic,
   Williams_R,
   Dist_to_support_ATR,
   Dist_to_resistance_ATR,
   Ret_3,
   Ret_12
);
}
