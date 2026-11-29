#ifndef TAHA_STRUCTURE_ANALYZER_MQH
#define TAHA_STRUCTURE_ANALYZER_MQH

#include "../Pivot/CPivotModel.mqh"
#include "../Pivot/CPivotValidator.mqh"
#include "CStructureLevel.mqh"
#include "CStructureEvent.mqh"
#include "CStructureStateMachine.mqh"

// TAHA_LAB_EA - Module 02
// CStructureAnalyzer
//
// DEVELOPMENT STATUS: CREATED - NOT OPERATIONAL
//
// Historical structure processing is not yet implemented.
// Analyze() must return -1 until the complete processing
// and transactional publication contracts are implemented.

class CStructureAnalyzer
{
private:
   CPivotValidator       m_pivotValidator;
   CStructureStateMachine m_stateMachine;

   CStructureLevel m_levels[];
   CStructureEvent m_events[];

   bool BuildHistoricalPivots(
      const MqlRates &rates[],
      const datetime currentBarTime,
      CPivotModel &pivots[]
   )
   {
      const int count=ArraySize(rates);

      if(count<5)
         return false;

      CPivotModel temporary[];
      MqlRates window[];

      if(ArrayResize(window,5)!=5)
         return false;

      for(int i=4;i<count;i++)
      {
         for(int j=0;j<5;j++)
            window[j]=rates[i-4+j];

         datetime confirmationTime=(i+1<count) ? rates[i+1].time : currentBarTime;
         if(confirmationTime<=window[4].time) return false;
         bool high=m_pivotValidator.IsPivotHigh(window);
         bool low=m_pivotValidator.IsPivotLow(window);

         if(high)
         {
            CPivotModel pivot;

            if(!pivot.Initialize(
               PIVOT_HIGH,
               window[2].high,
               window[2].time,
               confirmationTime
            ))
               return false;

            int n=ArraySize(temporary);

            if(ArrayResize(temporary,n+1)!=n+1)
               return false;

            temporary[n]=pivot;
         }

         if(low)
         {
            CPivotModel pivot;

            if(!pivot.Initialize(
               PIVOT_LOW,
               window[2].low,
               window[2].time,
               confirmationTime
            ))
               return false;

            int n=ArraySize(temporary);

            if(ArrayResize(temporary,n+1)!=n+1)
               return false;

            temporary[n]=pivot;
         }
      }

      return ArraySwap(pivots,temporary);
   }
   bool LoadClosedHistory(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int maxBarsToAnalyze,
      MqlRates &rates[],
      datetime &currentBarTime
   )
   {
      currentBarTime = 0;

      if(StringLen(symbol) == 0 ||
         maxBarsToAnalyze < 5)
         return false;

      int totalBars = Bars(symbol, timeframe);

      if(totalBars < 6)
         return false;

      int requested = MathMin(
         totalBars - 1,
         maxBarsToAnalyze
      );

      if(requested < 5)
         return false;

      MqlRates temporary[];

      ArraySetAsSeries(temporary, false);

      int copied = CopyRates(
         symbol,
         timeframe,
         1,
         requested,
         temporary
      );

      if(copied != requested)
         return false;

      datetime boundary = iTime(
         symbol,
         timeframe,
         0
      );

      if(boundary <= 0)
         return false;

      for(int i = 0; i < copied; i++)
      {
         if(temporary[i].time <= 0 ||
            temporary[i].time >= boundary)
            return false;

         if(i > 0 &&
            temporary[i].time <= temporary[i-1].time)
            return false;

         if(!MathIsValidNumber(temporary[i].open) ||
            !MathIsValidNumber(temporary[i].high) ||
            !MathIsValidNumber(temporary[i].low) ||
            !MathIsValidNumber(temporary[i].close))
            return false;

         if(temporary[i].low <= 0.0 ||
            temporary[i].high < temporary[i].low ||
            temporary[i].open < temporary[i].low ||
            temporary[i].open > temporary[i].high ||
            temporary[i].close < temporary[i].low ||
            temporary[i].close > temporary[i].high)
            return false;
      }

      if(!ArraySwap(rates, temporary))
         return false;

      currentBarTime = boundary;
      return true;
   }

public:
   bool ProcessStructure(
      const CPivotModel &pivots[],
      CStructureLevel &levels[]
   )
   {
      int pivotCount = ArraySize(pivots);
      ArrayResize(m_levels, pivotCount);

      double lastHighPrice = 0.0;
      double lastLowPrice = 0.0;
      ulong levelCounter = 1;

      // Process from oldest to newest (last index to first index)
      for(int i = pivotCount - 1; i >= 0; i--)
      {
         CPivotModel pivot = pivots[i];
         ENUM_STRUCTURE_LABEL label = LABEL_NONE;
         double price = pivot.GetPrice();

         if(pivot.GetType() == PIVOT_HIGH)
         {
            if(lastHighPrice == 0.0)
               label = LABEL_NONE;
            else if(price > lastHighPrice)
               label = LABEL_HH;
            else if(price < lastHighPrice)
               label = LABEL_LH;
            else
               label = LABEL_EH;

            lastHighPrice = price;
         }
         else if(pivot.GetType() == PIVOT_LOW)
         {
            if(lastLowPrice == 0.0)
               label = LABEL_NONE;
            else if(price < lastLowPrice)
               label = LABEL_LL;
            else if(price > lastLowPrice)
               label = LABEL_HL;
            else
               label = LABEL_EL;

            lastLowPrice = price;
         }

         CStructureLevel level;
         if(level.Initialize(
            levelCounter++,
            STRUCTURE_ROLE_INITIAL_REFERENCE,
            label,
            pivot,
            pivot.GetConfirmationTime()
         ))
         {
            m_levels[i] = level;
         }
      }

      if(ArrayResize(levels, pivotCount) != pivotCount)
         return false;

      for(int i = 0; i < pivotCount; i++)
      {
         levels[i] = m_levels[i];
      }
      return true;
   }

#ifdef TAHA_ANALYZER_TEST_MODE
   bool DiagnosticBuildHistoricalPivots(
      const MqlRates &rates[],
      const datetime currentBarTime,
      CPivotModel &pivots[]
   )
   {
      return BuildHistoricalPivots(rates,currentBarTime,pivots);
   }

   bool DiagnosticLoadClosedHistory(const string symbol,const ENUM_TIMEFRAMES timeframe,const int maxBarsToAnalyze,MqlRates &rates[],datetime &currentBarTime)
   {
      return LoadClosedHistory(symbol,timeframe,maxBarsToAnalyze,rates,currentBarTime);
   }
#endif

   CStructureAnalyzer()
   {
      m_stateMachine.Reset();
   }

   // P1-C intermediate implementation:
   // INITIAL_STRUCTURE_BREAK only. BOS remains unimplemented.
   int ReplayInitialStructure(
      const MqlRates &rates[],
      const datetime currentBarTime,
      CStructureEvent &events[]
   )
   {
      m_stateMachine.Reset();
      ArrayResize(m_levels, 0);
      ArrayResize(m_events, 0);

      if(ArrayResize(events, 0) != 0)
         return -1;

      const int rateCount = ArraySize(rates);

      if(rateCount < 5 ||
         currentBarTime <= rates[rateCount - 1].time)
         return -1;

      for(int i = 0; i < rateCount; i++)
      {
         if(rates[i].time <= 0 ||
            rates[i].time >= currentBarTime ||
            (i > 0 && rates[i].time <= rates[i - 1].time))
            return -1;

         if(!MathIsValidNumber(rates[i].open) ||
            !MathIsValidNumber(rates[i].high) ||
            !MathIsValidNumber(rates[i].low) ||
            !MathIsValidNumber(rates[i].close))
            return -1;

         if(rates[i].low <= 0.0 ||
            rates[i].high < rates[i].low ||
            rates[i].open < rates[i].low ||
            rates[i].open > rates[i].high ||
            rates[i].close < rates[i].low ||
            rates[i].close > rates[i].high)
            return -1;
      }

      CPivotModel pivots[];
      if(!BuildHistoricalPivots(rates, currentBarTime, pivots))
         return -1;

      CStructureLevel workingLevels[];
      CStructureEvent workingEvents[];
      CStructureEvent outputEvents[];
      CStructureStateMachine workingMachine;
      workingMachine.Reset();

      double lastHigh = 0.0;
      double lastLow = 0.0;
      ulong nextLevelId = 1;

      for(int i = 0; i < ArraySize(pivots); i++)
      {
         CPivotModel pivot = pivots[i];
         ENUM_STRUCTURE_LABEL label = LABEL_NONE;
         const double price = pivot.GetPrice();

         if(pivot.GetType() == PIVOT_HIGH)
         {
            if(lastHigh != 0.0)
            {
               if(price > lastHigh)
                  label = LABEL_HH;
               else if(price < lastHigh)
                  label = LABEL_LH;
               else
                  label = LABEL_EH;
            }
            lastHigh = price;
         }
         else if(pivot.GetType() == PIVOT_LOW)
         {
            if(lastLow != 0.0)
            {
               if(price < lastLow)
                  label = LABEL_LL;
               else if(price > lastLow)
                  label = LABEL_HL;
               else
                  label = LABEL_EL;
            }
            lastLow = price;
         }
         else
         {
            return -1;
         }

         CStructureLevel level;
         if(!level.Initialize(
            nextLevelId++,
            STRUCTURE_ROLE_INITIAL_REFERENCE,
            label,
            pivot,
            pivot.GetConfirmationTime()
         ))
            return -1;

         const int count = ArraySize(workingLevels);
         if(ArrayResize(workingLevels, count + 1) != count + 1)
            return -1;

         workingLevels[count] = level;
      }

      // Find the first close outside the confirmed initial envelope.
      for(int barIdx = 0; barIdx < rateCount; barIdx++)
      {
         const datetime breakTime = rates[barIdx].time;
         const datetime confirmationTime =
            (barIdx + 1 < rateCount)
            ? rates[barIdx + 1].time
            : currentBarTime;

         if(confirmationTime <= breakTime)
            return -1;

         int highIdx = -1;
         int lowIdx = -1;

         for(int i = 0; i < ArraySize(workingLevels); i++)
         {
            if(workingLevels[i].GetConfirmationTime() > breakTime)
               continue;

            if(workingLevels[i].GetPivotType() == PIVOT_HIGH)
            {
               if(highIdx < 0)
                  highIdx = i;
               else if(
                  workingLevels[i].GetPrice() >
                     workingLevels[highIdx].GetPrice() ||
                  (workingLevels[i].GetPrice() ==
                     workingLevels[highIdx].GetPrice() &&
                   workingLevels[i].GetLevelId() <
                     workingLevels[highIdx].GetLevelId())
               )
                  highIdx = i;
            }
            else if(workingLevels[i].GetPivotType() == PIVOT_LOW)
            {
               if(lowIdx < 0)
                  lowIdx = i;
               else if(
                  workingLevels[i].GetPrice() <
                     workingLevels[lowIdx].GetPrice() ||
                  (workingLevels[i].GetPrice() ==
                     workingLevels[lowIdx].GetPrice() &&
                   workingLevels[i].GetLevelId() <
                     workingLevels[lowIdx].GetLevelId())
               )
                  lowIdx = i;
            }
         }

         if(highIdx < 0 || lowIdx < 0)
            continue;

         int brokenIdx = -1;
         ENUM_STRUCTURE_BREAK_DIRECTION direction = STRUCTURE_BREAK_NONE;

         if(rates[barIdx].close > workingLevels[highIdx].GetPrice())
         {
            brokenIdx = highIdx;
            direction = STRUCTURE_BREAK_BULLISH;
         }
         else if(rates[barIdx].close < workingLevels[lowIdx].GetPrice())
         {
            brokenIdx = lowIdx;
            direction = STRUCTURE_BREAK_BEARISH;
         }

         if(brokenIdx < 0)
            continue;

         CStructureEvent event;
         if(!event.Initialize(
            1,
            INITIAL_STRUCTURE_BREAK,
            direction,
            workingLevels[brokenIdx].GetLevelId(),
            workingLevels[brokenIdx].GetPrice(),
            workingLevels[brokenIdx].GetPivotTime(),
            breakTime,
            confirmationTime,
            rates[barIdx].close
         ))
            return -1;

         if(ArrayResize(workingEvents, 1) != 1 ||
            ArrayResize(outputEvents, 1) != 1)
            return -1;

         if(!workingMachine.ApplyEvent(event))
            return -1;

         if(!workingLevels[brokenIdx].Consume(confirmationTime))
            return -1;

         workingEvents[0] = event;
         outputEvents[0] = event;

         // BOS is intentionally not implemented in this intermediate patch.
         break;
      }

      // Continue replay with BOS levels confirmed after initial structure.
      if(ArraySize(workingEvents) == 1)
      {
         const datetime initialConfirmation =
            workingEvents[0].GetConfirmationTime();
         const datetime initialBreak =
            workingEvents[0].GetBreakCandleTime();
         datetime bosBoundary = initialConfirmation;

         if(ArraySize(pivots) != ArraySize(workingLevels))
            return -1;

         // Preserve level IDs while assigning the BOS role to eligible pivots.
         for(int i = 0; i < ArraySize(workingLevels); i++)
         {
            const ENUM_STRUCTURE_LABEL label = workingLevels[i].GetLabel();
            if(workingLevels[i].GetConfirmationTime() <= initialConfirmation ||
               (label != LABEL_HH && label != LABEL_LL))
               continue;

            CStructureLevel bosLevel;
            if(!bosLevel.Initialize(
               workingLevels[i].GetLevelId(),
               STRUCTURE_ROLE_BOS_REFERENCE,
               label,
               pivots[i],
               pivots[i].GetConfirmationTime()
            ))
               return -1;

            workingLevels[i] = bosLevel;
         }

         for(int barIdx = 0; barIdx < rateCount; barIdx++)
         {
            const datetime breakTime = rates[barIdx].time;
            if(breakTime <= initialBreak)
               continue;

            const datetime confirmationTime =
               (barIdx + 1 < rateCount)
               ? rates[barIdx + 1].time
               : currentBarTime;

            if(confirmationTime <= breakTime)
               return -1;

            const ENUM_STRUCTURE_DIRECTION structureDirection =
               workingMachine.GetDirection();

            if(structureDirection != STRUCTURE_BULLISH &&
               structureDirection != STRUCTURE_BEARISH)
               return -1;

            // Select confirmed pivots by pivot time, independently of BOS state.
            ENUM_PIVOT_TYPE oppositeType =
               (structureDirection == STRUCTURE_BULLISH) ? PIVOT_HIGH : PIVOT_LOW;
            ENUM_PIVOT_TYPE protectedType =
               (structureDirection == STRUCTURE_BULLISH) ? PIVOT_LOW : PIVOT_HIGH;

            int oppositeIdx = -1;
            for(int i = 0; i < ArraySize(pivots); i++)
            {
               if(pivots[i].GetConfirmationTime() > breakTime ||
                  pivots[i].GetType() != oppositeType)
                  continue;

               if(oppositeIdx < 0 ||
                  pivots[i].GetPivotTime() > pivots[oppositeIdx].GetPivotTime())
                  oppositeIdx = i;
            }

            int protectedIdx = -1;
            if(oppositeIdx >= 0)
            {
               const datetime oppositeTime = pivots[oppositeIdx].GetPivotTime();
               for(int i = 0; i < ArraySize(pivots); i++)
               {
                  if(pivots[i].GetConfirmationTime() > breakTime ||
                     pivots[i].GetType() != protectedType ||
                     pivots[i].GetPivotTime() >= oppositeTime)
                     continue;

                  if(protectedIdx < 0 ||
                     pivots[i].GetPivotTime() > pivots[protectedIdx].GetPivotTime())
                     protectedIdx = i;
               }
            }

            bool chochBroken = false;
            if(protectedIdx >= 0)
            {
               if(structureDirection == STRUCTURE_BULLISH)
                  chochBroken = rates[barIdx].close < pivots[protectedIdx].GetPrice();
               else
                  chochBroken = rates[barIdx].close > pivots[protectedIdx].GetPrice();
            }

            if(chochBroken)
            {
               const bool bullishChoch = (structureDirection == STRUCTURE_BEARISH);
               const ENUM_STRUCTURE_EVENT_TYPE chochType =
                  bullishChoch ? BULLISH_CHOCH : BEARISH_CHOCH;
               const ENUM_STRUCTURE_BREAK_DIRECTION chochDirection =
                  bullishChoch ? STRUCTURE_BREAK_BULLISH : STRUCTURE_BREAK_BEARISH;

               CStructureLevel protectedLevel;
               if(!protectedLevel.Initialize(
                  nextLevelId,
                  STRUCTURE_ROLE_PROTECTED_PIVOT,
                  workingLevels[protectedIdx].GetLabel(),
                  pivots[protectedIdx],
                  breakTime
               ))
                  return -1;

               const int eventCount = ArraySize(workingEvents);
               const int levelCount = ArraySize(workingLevels);
               CStructureEvent event;
               if(!event.Initialize(
                  (ulong)eventCount + 1,
                  chochType,
                  chochDirection,
                  nextLevelId,
                  pivots[protectedIdx].GetPrice(),
                  pivots[protectedIdx].GetPivotTime(),
                  breakTime,
                  confirmationTime,
                  rates[barIdx].close
               ))
                  return -1;

               if(ArrayResize(workingLevels, levelCount + 1) != levelCount + 1 ||
                  ArrayResize(workingEvents, eventCount + 1) != eventCount + 1 ||
                  ArrayResize(outputEvents, eventCount + 1) != eventCount + 1)
                  return -1;

               if(!workingMachine.ApplyEvent(event))
                  return -1;

               if(!protectedLevel.Consume(confirmationTime))
                  return -1;

               workingLevels[levelCount] = protectedLevel;
               nextLevelId++;

               // Retire old active BOS references at the accepted boundary.
               for(int i = 0; i < levelCount; i++)
               {
                  if(workingLevels[i].GetRole() == STRUCTURE_ROLE_BOS_REFERENCE &&
                     workingLevels[i].GetState() == LEVEL_ACTIVE &&
                     workingLevels[i].GetConfirmationTime() <= confirmationTime &&
                     workingLevels[i].GetActivationTime() <= confirmationTime)
                  {
                     if(!workingLevels[i].Retire(confirmationTime))
                        return -1;
                  }
               }

               bosBoundary = confirmationTime;
               workingEvents[eventCount] = event;
               outputEvents[eventCount] = event;
               continue;
            }

            int brokenIndexes[];
            int oldestIdx = -1;

            for(int i = 0; i < ArraySize(workingLevels); i++)
            {
               if(workingLevels[i].GetRole() != STRUCTURE_ROLE_BOS_REFERENCE ||
                   workingLevels[i].GetState() != LEVEL_ACTIVE ||
                  workingLevels[i].GetConfirmationTime() <= bosBoundary ||
                  workingLevels[i].GetConfirmationTime() > breakTime ||
                  workingLevels[i].GetActivationTime() > breakTime)
                  continue;

               bool broken = false;
               if(structureDirection == STRUCTURE_BULLISH &&
                  workingLevels[i].GetLabel() == LABEL_HH &&
                  rates[barIdx].close > workingLevels[i].GetPrice())
                  broken = true;
               else if(structureDirection == STRUCTURE_BEARISH &&
                       workingLevels[i].GetLabel() == LABEL_LL &&
                       rates[barIdx].close < workingLevels[i].GetPrice())
                  broken = true;

               if(!broken)
                  continue;

               const int brokenCount = ArraySize(brokenIndexes);
               if(ArrayResize(brokenIndexes, brokenCount + 1) != brokenCount + 1)
                  return -1;
               brokenIndexes[brokenCount] = i;

               if(oldestIdx < 0)
                  oldestIdx = i;
               else if(
                  workingLevels[i].GetConfirmationTime() <
                     workingLevels[oldestIdx].GetConfirmationTime() ||
                  (workingLevels[i].GetConfirmationTime() ==
                     workingLevels[oldestIdx].GetConfirmationTime() &&
                   workingLevels[i].GetLevelId() <
                     workingLevels[oldestIdx].GetLevelId())
               )
                  oldestIdx = i;
            }

            if(oldestIdx < 0)
               continue;

            const bool bullish = (structureDirection == STRUCTURE_BULLISH);
            const ENUM_STRUCTURE_EVENT_TYPE eventType =
               bullish ? BULLISH_BOS : BEARISH_BOS;
            const ENUM_STRUCTURE_BREAK_DIRECTION direction =
               bullish ? STRUCTURE_BREAK_BULLISH : STRUCTURE_BREAK_BEARISH;
            const int eventCount = ArraySize(workingEvents);

            CStructureEvent event;
            if(!event.Initialize(
               (ulong)eventCount + 1,
               eventType,
               direction,
               workingLevels[oldestIdx].GetLevelId(),
               workingLevels[oldestIdx].GetPrice(),
               workingLevels[oldestIdx].GetPivotTime(),
               breakTime,
               confirmationTime,
               rates[barIdx].close
            ))
               return -1;

            if(ArrayResize(workingEvents, eventCount + 1) != eventCount + 1 ||
               ArrayResize(outputEvents, eventCount + 1) != eventCount + 1)
               return -1;

            if(!workingMachine.ApplyEvent(event))
               return -1;

            for(int i = 0; i < ArraySize(brokenIndexes); i++)
            {
               if(!workingLevels[brokenIndexes[i]].Consume(confirmationTime))
                  return -1;
            }

            workingEvents[eventCount] = event;
            outputEvents[eventCount] = event;
         }
      }
      // Publish only after the local replay succeeds.
      if(!ArraySwap(m_levels, workingLevels))
         return -1;

      if(!ArraySwap(m_events, workingEvents))
      {
         ArrayResize(m_levels, 0);
         return -1;
      }

      if(!ArraySwap(events, outputEvents))
      {
         ArrayResize(m_levels, 0);
         ArrayResize(m_events, 0);
         return -1;
      }

      m_stateMachine = workingMachine;
      return ArraySize(events);
   }

   int Analyze(
      const string symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int maxBarsToAnalyze,
      CStructureEvent &events[]
   )
   {
      m_stateMachine.Reset();
      ArrayResize(m_levels, 0);
      ArrayResize(m_events, 0);

      if(ArrayResize(events, 0) != 0)
         return -1;

      MqlRates rates[];
      datetime currentBarTime = 0;

      if(!LoadClosedHistory(
         symbol,
         timeframe,
         maxBarsToAnalyze,
         rates,
         currentBarTime
      ))
         return -1;

      return ReplayInitialStructure(rates, currentBarTime, events);
   }

#ifdef TAHA_ANALYZER_TEST_MODE
   int DiagnosticReplayInitialStructure(
      const MqlRates &rates[],
      const datetime currentBarTime,
      CStructureEvent &events[]
   )
   {
      return ReplayInitialStructure(rates, currentBarTime, events);
   }

   int DiagnosticCopyLevels(CStructureLevel &levels[])
   {
      const int count = ArraySize(m_levels);
      if(ArrayResize(levels, count) != count)
         return -1;

      for(int i = 0; i < count; i++)
         levels[i] = m_levels[i];

      return count;
   }
#endif
   ENUM_STRUCTURE_DIRECTION GetDirection() const
   {
      return m_stateMachine.GetDirection();
   }

   int GetLevelCount() const
   {
      return ArraySize(m_levels);
   }

   int GetEventCount() const
   {
      return ArraySize(m_events);
   }
};

#endif
