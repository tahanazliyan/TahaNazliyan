#ifndef TAHA_PIVOT_DETECTOR_MQH
#define TAHA_PIVOT_DETECTOR_MQH

//+------------------------------------------------------------------+
//| TAHA_LAB_EA                                                       |
//| Module 01: Mechanical Pivot Identification                       |
//| Class: CPivotDetector                                            |
//| Strategy Version: 1.0                                            |
//+------------------------------------------------------------------+

#include "CPivotModel.mqh"
#include "CPivotValidator.mqh"

//+------------------------------------------------------------------+

class CPivotDetector
{
private:

   string          m_symbol;
   ENUM_TIMEFRAMES m_timeframe;

   datetime        m_lastProcessedBarTime;

   CPivotValidator m_validator;

public:

   CPivotDetector()
   {
      m_symbol = _Symbol;
      m_timeframe = PERIOD_CURRENT;
      m_lastProcessedBarTime = 0;
   }

   // Configure detector.

   void Configure(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe
   )
   {
      m_symbol = symbol;
      m_timeframe = timeframe;
      m_lastProcessedBarTime = 0;
   }

   // Reset processing state.

   void Reset()
   {
      m_lastProcessedBarTime = 0;
   }

   // Detect confirmed pivots using five closed candles.

   bool Detect(
      CPivotModel &pivotHigh,
      CPivotModel &pivotLow
   )
   {
      pivotHigh.Reset();
      pivotLow.Reset();

      // Current bar opening time.

      datetime currentBarTime = iTime(
         m_symbol,
         m_timeframe,
         0
      );

      if(currentBarTime <= 0)
         return false;

      // Avoid repeated processing.

      if(currentBarTime == m_lastProcessedBarTime)
         return false;

      // Require at least six available candles.

      if(Bars(m_symbol, m_timeframe) < 6)
         return false;

      MqlRates rates[];

      ArraySetAsSeries(rates, false);

      // Copy five CLOSED candles, shifts 1 through 5.

      int copied = CopyRates(
         m_symbol,
         m_timeframe,
         1,
         5,
         rates
      );

      if(copied != 5)
         return false;

      // CopyRates physical order:
      // rates[0] = Bar 5
      // rates[1] = Bar 4
      // rates[2] = Bar 3
      // rates[3] = Bar 2
      // rates[4] = Bar 1

      if(rates[4].time >= currentBarTime)
         return false;

      if(!m_validator.AreCandlesValid(rates))
         return false;

      bool highFound = m_validator.IsPivotHigh(rates);
      bool lowFound  = m_validator.IsPivotLow(rates);

      if(highFound)
      {
         if(!pivotHigh.Initialize(
            PIVOT_HIGH,
            rates[2].high,
            rates[2].time,
            currentBarTime
         ))
         {
            return false;
         }
      }

      if(lowFound)
      {
         if(!pivotLow.Initialize(
            PIVOT_LOW,
            rates[2].low,
            rates[2].time,
            currentBarTime
         ))
         {
            pivotHigh.Reset();
            return false;
         }
      }

      // Mark bar as successfully processed.

      m_lastProcessedBarTime = currentBarTime;

      return true;
   }
};

#endif
