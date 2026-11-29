#ifndef TAHA_STRUCTURE_LEVEL_MQH
#define TAHA_STRUCTURE_LEVEL_MQH

#include "../Pivot/CPivotModel.mqh"

// TAHA_LAB_EA - Module 02
// Structural Level Data Model

enum ENUM_STRUCTURE_LABEL
{
   LABEL_NONE = 0,
   LABEL_HH,   // Higher High
   LABEL_LH,   // Lower High
   LABEL_HL,   // Higher Low
   LABEL_LL,   // Lower Low
   LABEL_EH,   // Equal High
   LABEL_EL    // Equal Low
};

enum ENUM_STRUCTURE_LEVEL_STATE
{
   LEVEL_UNDEFINED = 0,
   LEVEL_ACTIVE,
   LEVEL_CONSUMED,
   LEVEL_RETIRED
};

enum ENUM_STRUCTURE_LEVEL_ROLE
{
   STRUCTURE_ROLE_NONE = 0,
   STRUCTURE_ROLE_INITIAL_REFERENCE,
   STRUCTURE_ROLE_BOS_REFERENCE,
   STRUCTURE_ROLE_PROTECTED_PIVOT
};

class CStructureLevel
{
private:

   ulong m_levelId;

   ENUM_STRUCTURE_LEVEL_ROLE  m_role;
   ENUM_STRUCTURE_LEVEL_STATE m_state;
   ENUM_STRUCTURE_LABEL       m_label;

   ENUM_PIVOT_TYPE m_pivotType;

   double   m_price;
   datetime m_pivotTime;
   datetime m_confirmationTime;
   datetime m_activationTime;
   datetime m_terminationTime;

   ulong m_wickBreakCount;
   datetime m_lastWickBreakBarTime;

   bool m_initialized;

public:

   CStructureLevel()
   {
      m_levelId = 0;

      m_role = STRUCTURE_ROLE_NONE;
      m_state = LEVEL_UNDEFINED;
      m_label = LABEL_NONE;

      m_pivotType = PIVOT_NONE;

      m_price = 0.0;
      m_pivotTime = 0;
      m_confirmationTime = 0;
      m_activationTime = 0;
      m_terminationTime = 0;

      m_wickBreakCount = 0;
      m_lastWickBreakBarTime = 0;
      m_initialized = false;
   }

   bool Initialize(
      const ulong levelId,
      const ENUM_STRUCTURE_LEVEL_ROLE role,
      const ENUM_STRUCTURE_LABEL label,
      const CPivotModel &pivot,
      const datetime activationTime
   )
   {
      if(m_initialized)
         return false;

      if(levelId == 0)
         return false;

      if(role != STRUCTURE_ROLE_INITIAL_REFERENCE &&
         role != STRUCTURE_ROLE_BOS_REFERENCE &&
         role != STRUCTURE_ROLE_PROTECTED_PIVOT)
         return false;

      if(!pivot.IsConfirmed())
         return false;

      if(pivot.GetType() != PIVOT_HIGH &&
         pivot.GetType() != PIVOT_LOW)
         return false;

      if(activationTime < pivot.GetConfirmationTime())
         return false;

      m_levelId = levelId;
      m_role = role;
      m_label = label;
      m_state = LEVEL_ACTIVE;

      m_pivotType = pivot.GetType();
      m_price = pivot.GetPrice();
      m_pivotTime = pivot.GetPivotTime();
      m_confirmationTime = pivot.GetConfirmationTime();
      m_activationTime = activationTime;

      m_initialized = true;

      return true;
   }

   bool Consume(const datetime eventTime)
   {
      if(!m_initialized || m_state != LEVEL_ACTIVE)
         return false;

      if(eventTime < m_activationTime)
         return false;

      m_terminationTime = eventTime;
      m_state = LEVEL_CONSUMED;

      return true;
   }

   bool Retire(const datetime eventTime)
   {
      if(!m_initialized || m_state != LEVEL_ACTIVE)
         return false;

      if(eventTime < m_activationTime)
         return false;

      m_terminationTime = eventTime;
      m_state = LEVEL_RETIRED;

      return true;
   }

   bool IncrementWickBreak(const datetime barTime)
   {
      if(!m_initialized || m_state != LEVEL_ACTIVE)
         return false;

      if(barTime <= 0)
         return false;

      if(barTime < m_activationTime)
         return false;

      if(barTime <= m_lastWickBreakBarTime)
         return false;

      if(m_wickBreakCount == ULONG_MAX)
         return false;

      m_wickBreakCount++;
      m_lastWickBreakBarTime = barTime;

      return true;
   }

   ENUM_STRUCTURE_LABEL GetLabel() const
   {
      return m_label;
   }

   ulong GetLevelId() const
   {
      return m_levelId;
   }

   ENUM_STRUCTURE_LEVEL_ROLE GetRole() const
   {
      return m_role;
   }

   ENUM_STRUCTURE_LEVEL_STATE GetState() const
   {
      return m_state;
   }

   ENUM_PIVOT_TYPE GetPivotType() const
   {
      return m_pivotType;
   }

   double GetPrice() const
   {
      return m_price;
   }

   datetime GetPivotTime() const
   {
      return m_pivotTime;
   }

   datetime GetConfirmationTime() const
   {
      return m_confirmationTime;
   }

   datetime GetActivationTime() const
   {
      return m_activationTime;
   }

   datetime GetTerminationTime() const
   {
      return m_terminationTime;
   }

   ulong GetWickBreakCount() const
   {
      return m_wickBreakCount;
   }

   bool IsInitialized() const
   {
      return m_initialized;
   }
};

#endif
