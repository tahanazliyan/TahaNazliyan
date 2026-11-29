#ifndef TAHA_PIVOT_HISTORY_MQH
#define TAHA_PIVOT_HISTORY_MQH

//+------------------------------------------------------------------+
//| TAHA_LAB_EA                                                       |
//| Module 01: Historical Pivot Collection                           |
//| Class: CPivotHistory                                             |
//| Strategy Version: 1.0                                            |
//+------------------------------------------------------------------+

#include "CPivotModel.mqh"
#include "CPivotValidator.mqh"

//+------------------------------------------------------------------+

class CPivotHistory
{
private:

   CPivotValidator m_validator;

public:

   // Scan historical confirmed pivots.
   //
   // Return:
   // >= 0 : Number of detected pivots.
   // -1   : Invalid parameters or history failure.
   //
   // Results are ordered newest to oldest.
   // Simultaneous pivots: HIGH before LOW.

   int Scan(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int maxPivots,
      const int maxBarsToScan,
      CPivotModel &results[]
   )
   {
      ArrayResize(results, 0);

      if(symbol == "")
         return -1;

      if(maxPivots <= 0)
         return -1;

      if(maxBarsToScan < 5)
         return -1;

      // Total available bars includes current bar.

      int totalBars = Bars(symbol, timeframe);

      if(totalBars < 6)
         return -1;

      // Never include current forming candle.

      int availableClosed = totalBars - 1;

      int requested = MathMin(
         availableClosed,
         maxBarsToScan
      );

      if(requested < 5)
         return -1;

      MqlRates rates[];

      ArraySetAsSeries(rates, false);

      int copied = CopyRates(
         symbol,
         timeframe,
         1,
         requested,
         rates
      );

      if(copied < 5)
         return -1;

      // CopyRates physical storage:
      // rates[0] = oldest copied candle.
      // rates[copied-1] = newest closed candle.

      int found = 0;

      for(int candidate = copied - 3;
          candidate >= 2;
          candidate--)
      {
         if(found >= maxPivots)
            break;

         MqlRates window[];

         ArrayResize(window, 5);
         ArraySetAsSeries(window, false);

         for(int j = 0; j < 5; j++)
         {
            window[j] = rates[candidate - 2 + j];
         }

         if(!m_validator.AreCandlesValid(window))
            return -1;

         // Confirmation occurs at the opening
         // of the candle following the rightmost
         // candle in the five-candle window.

         datetime confirmationTime;

         if(candidate + 3 < copied)
         {
            confirmationTime = rates[candidate + 3].time;
         }
         else
         {
            confirmationTime = iTime(
               symbol,
               timeframe,
               0
            );
         }

         if(confirmationTime <= window[2].time)
            return -1;

         bool highFound = m_validator.IsPivotHigh(window);
         bool lowFound  = m_validator.IsPivotLow(window);

         if(highFound && found < maxPivots)
         {
            CPivotModel pivot;

            if(!pivot.Initialize(
               PIVOT_HIGH,
               window[2].high,
               window[2].time,
               confirmationTime
            ))
               return -1;

            if(ArrayResize(results, found + 1) != found + 1)
               return -1;

            results[found] = pivot;
            found++;
         }

         if(lowFound && found < maxPivots)
         {
            CPivotModel pivot;

            if(!pivot.Initialize(
               PIVOT_LOW,
               window[2].low,
               window[2].time,
               confirmationTime
            ))
               return -1;

            if(ArrayResize(results, found + 1) != found + 1)
               return -1;

            results[found] = pivot;
            found++;
         }
      }

      return found;
   }
};

#endif