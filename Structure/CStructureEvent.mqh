#ifndef TAHA_STRUCTURE_EVENT_MQH
#define TAHA_STRUCTURE_EVENT_MQH

//+------------------------------------------------------------------+
//| TAHA_LAB_EA                                                       |
//| Module 02: Mechanical Market Structure                            |
//| Class: CStructureEvent                                           |
//| Immutable confirmed structural event model                       |
//+------------------------------------------------------------------+

enum ENUM_STRUCTURE_EVENT_TYPE
{
   STRUCTURE_EVENT_NONE = 0,
   INITIAL_STRUCTURE_BREAK,
   BULLISH_BOS,
   BEARISH_BOS,
   BULLISH_CHOCH,
   BEARISH_CHOCH
};

enum ENUM_STRUCTURE_BREAK_DIRECTION
{
   STRUCTURE_BREAK_NONE = 0,
   STRUCTURE_BREAK_BULLISH,
   STRUCTURE_BREAK_BEARISH
};

class CStructureEvent
{
private:

   ulong m_eventId;
   ulong m_brokenLevelId;

   ENUM_STRUCTURE_EVENT_TYPE m_type;
   ENUM_STRUCTURE_BREAK_DIRECTION m_direction;

   double m_brokenLevelPrice;
   double m_breakClosePrice;

   datetime m_brokenPivotTime;
   datetime m_breakCandleTime;
   datetime m_confirmationTime;

   bool m_initialized;

public:

   CStructureEvent()
   {
      m_eventId = 0;
      m_brokenLevelId = 0;

      m_type = STRUCTURE_EVENT_NONE;
      m_direction = STRUCTURE_BREAK_NONE;

      m_brokenLevelPrice = 0.0;
      m_breakClosePrice = 0.0;

      m_brokenPivotTime = 0;
      m_breakCandleTime = 0;
      m_confirmationTime = 0;

      m_initialized = false;
   }

   bool Initialize(
      const ulong eventId,
      const ENUM_STRUCTURE_EVENT_TYPE type,
      const ENUM_STRUCTURE_BREAK_DIRECTION direction,
      const ulong brokenLevelId,
      const double brokenLevelPrice,
      const datetime brokenPivotTime,
      const datetime breakCandleTime,
      const datetime confirmationTime,
      const double breakClosePrice
   )
   {
      if(m_initialized)
         return false;

      if(eventId == 0 || brokenLevelId == 0)
         return false;

      if(type != INITIAL_STRUCTURE_BREAK &&
         type != BULLISH_BOS &&
         type != BEARISH_BOS &&
         type != BULLISH_CHOCH &&
         type != BEARISH_CHOCH)
         return false;

      if(direction != STRUCTURE_BREAK_BULLISH &&
         direction != STRUCTURE_BREAK_BEARISH)
         return false;

      if(!MathIsValidNumber(brokenLevelPrice) ||
         !MathIsValidNumber(breakClosePrice))
         return false;

      if(brokenLevelPrice <= 0.0 ||
         breakClosePrice <= 0.0)
         return false;

      if(brokenPivotTime <= 0 ||
         breakCandleTime <= brokenPivotTime ||
         confirmationTime <= breakCandleTime)
         return false;

      if(direction == STRUCTURE_BREAK_BULLISH)
      {
         if(breakClosePrice <= brokenLevelPrice)
            return false;
      }
      else
      {
         if(breakClosePrice >= brokenLevelPrice)
            return false;
      }

      if(type == BULLISH_BOS ||
         type == BULLISH_CHOCH)
      {
         if(direction != STRUCTURE_BREAK_BULLISH)
            return false;
      }

      if(type == BEARISH_BOS ||
         type == BEARISH_CHOCH)
      {
         if(direction != STRUCTURE_BREAK_BEARISH)
            return false;
      }

      m_eventId = eventId;
      m_brokenLevelId = brokenLevelId;

      m_type = type;
      m_direction = direction;

      m_brokenLevelPrice = brokenLevelPrice;
      m_breakClosePrice = breakClosePrice;

      m_brokenPivotTime = brokenPivotTime;
      m_breakCandleTime = breakCandleTime;
      m_confirmationTime = confirmationTime;

      m_initialized = true;

      return true;
   }

   bool IsInitialized() const
   {
      return m_initialized;
   }

   ulong GetEventId() const
   {
      return m_eventId;
   }

   ulong GetBrokenLevelId() const
   {
      return m_brokenLevelId;
   }

   ENUM_STRUCTURE_EVENT_TYPE GetType() const
   {
      return m_type;
   }

   ENUM_STRUCTURE_BREAK_DIRECTION GetDirection() const
   {
      return m_direction;
   }

   double GetBrokenLevelPrice() const
   {
      return m_brokenLevelPrice;
   }

   double GetBreakClosePrice() const
   {
      return m_breakClosePrice;
   }

   datetime GetBrokenPivotTime() const
   {
      return m_brokenPivotTime;
   }

   datetime GetBreakCandleTime() const
   {
      return m_breakCandleTime;
   }

   datetime GetConfirmationTime() const
   {
      return m_confirmationTime;
   }
};

#endif
