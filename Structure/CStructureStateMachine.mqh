#ifndef TAHA_STRUCTURE_STATE_MACHINE_MQH
#define TAHA_STRUCTURE_STATE_MACHINE_MQH

#include "CStructureEvent.mqh"

//+------------------------------------------------------------------+
//| TAHA_LAB_EA                                                       |
//| Module 02: Mechanical Market Structure                            |
//| Class: CStructureStateMachine                                     |
//+------------------------------------------------------------------+

enum ENUM_STRUCTURE_DIRECTION
{
   STRUCTURE_UNKNOWN = 0,
   STRUCTURE_BULLISH,
   STRUCTURE_BEARISH
};

class CStructureStateMachine
{
private:

   ENUM_STRUCTURE_DIRECTION m_direction;

   ulong m_lastEventId;

   datetime m_lastConfirmationTime;
   datetime m_lastBreakCandleTime;

   ulong m_acceptedEventCount;

public:

   CStructureStateMachine()
   {
      Reset();
   }

   void Reset()
   {
      m_direction = STRUCTURE_UNKNOWN;

      m_lastEventId = 0;
      m_lastConfirmationTime = 0;
      m_lastBreakCandleTime = 0;

      m_acceptedEventCount = 0;
   }

   bool ApplyEvent(const CStructureEvent &event)
   {
      if(!event.IsInitialized())
         return false;

      if(event.GetEventId() == 0)
         return false;

      if(event.GetEventId() <= m_lastEventId)
         return false;

      if(event.GetConfirmationTime() <=
         m_lastConfirmationTime)
         return false;

      if(event.GetBreakCandleTime() <=
         m_lastBreakCandleTime)
         return false;

      ENUM_STRUCTURE_DIRECTION nextDirection =
         m_direction;

      ENUM_STRUCTURE_EVENT_TYPE eventType =
         event.GetType();

      if(m_direction == STRUCTURE_UNKNOWN)
      {
         if(eventType != INITIAL_STRUCTURE_BREAK)
            return false;

         if(event.GetDirection() ==
            STRUCTURE_BREAK_BULLISH)
         {
            nextDirection = STRUCTURE_BULLISH;
         }
         else if(event.GetDirection() ==
                 STRUCTURE_BREAK_BEARISH)
         {
            nextDirection = STRUCTURE_BEARISH;
         }
         else
         {
            return false;
         }
      }
      else if(m_direction == STRUCTURE_BULLISH)
      {
         if(eventType == BULLISH_BOS)
         {
            nextDirection = STRUCTURE_BULLISH;
         }
         else if(eventType == BEARISH_CHOCH)
         {
            nextDirection = STRUCTURE_BEARISH;
         }
         else
         {
            return false;
         }
      }
      else if(m_direction == STRUCTURE_BEARISH)
      {
         if(eventType == BEARISH_BOS)
         {
            nextDirection = STRUCTURE_BEARISH;
         }
         else if(eventType == BULLISH_CHOCH)
         {
            nextDirection = STRUCTURE_BULLISH;
         }
         else
         {
            return false;
         }
      }
      else
      {
         return false;
      }

      if(m_acceptedEventCount == ULONG_MAX)
         return false;

      m_direction = nextDirection;

      m_lastEventId = event.GetEventId();
      m_lastConfirmationTime =
         event.GetConfirmationTime();
      m_lastBreakCandleTime =
         event.GetBreakCandleTime();

      m_acceptedEventCount++;

      return true;
   }

   ENUM_STRUCTURE_DIRECTION GetDirection() const
   {
      return m_direction;
   }

   ulong GetLastEventId() const
   {
      return m_lastEventId;
   }

   datetime GetLastConfirmationTime() const
   {
      return m_lastConfirmationTime;
   }

   datetime GetLastBreakCandleTime() const
   {
      return m_lastBreakCandleTime;
   }

   ulong GetAcceptedEventCount() const
   {
      return m_acceptedEventCount;
   }
};

#endif