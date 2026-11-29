#ifndef TAHA_PIVOT_VALIDATOR_MQH
#define TAHA_PIVOT_VALIDATOR_MQH

//+------------------------------------------------------------------+
//| TAHA_LAB_EA                                                       |
//| Module 01: Mechanical Pivot Identification                       |
//| Class: CPivotValidator                                           |
//| Strategy Version: 1.0                                            |
//+------------------------------------------------------------------+

class CPivotValidator
{
private:

   // Validate five consecutive chronological candles.

   bool ValidateCandles(const MqlRates &candles[])
   {
      if(ArraySize(candles) != 5)
         return false;

      for(int i = 0; i < 5; i++)
      {
         if(candles[i].time <= 0)
            return false;

         if(!MathIsValidNumber(candles[i].high))
            return false;

         if(!MathIsValidNumber(candles[i].low))
            return false;

         if(!MathIsValidNumber(candles[i].open))
            return false;

         if(!MathIsValidNumber(candles[i].close))
            return false;

         if(candles[i].high <= 0.0)
            return false;

         if(candles[i].low <= 0.0)
            return false;

         if(candles[i].high < candles[i].low)
            return false;

         if(candles[i].open > candles[i].high ||
            candles[i].open < candles[i].low)
            return false;

         if(candles[i].close > candles[i].high ||
            candles[i].close < candles[i].low)
            return false;

         if(i > 0)
         {
            if(candles[i].time <= candles[i-1].time)
               return false;
         }
      }

      return true;
   }

public:

   bool AreCandlesValid(const MqlRates &candles[])
   {
      return ValidateCandles(candles);
   }

   // Input order:
   // [0] Oldest
   // [1] Left
   // [2] Pivot candidate
   // [3] Right
   // [4] Newest closed candle

   bool IsPivotHigh(const MqlRates &candles[])
   {
      if(!ValidateCandles(candles))
         return false;

      const double candidate = candles[2].high;

      return (
         candidate > candles[0].high &&
         candidate > candles[1].high &&
         candidate > candles[3].high &&
         candidate > candles[4].high
      );
   }

   bool IsPivotLow(const MqlRates &candles[])
   {
      if(!ValidateCandles(candles))
         return false;

      const double candidate = candles[2].low;

      return (
         candidate < candles[0].low &&
         candidate < candles[1].low &&
         candidate < candles[3].low &&
         candidate < candles[4].low
      );
   }
};

#endif
