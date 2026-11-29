#ifndef TAHA_PIVOT_MODEL_MQH
#define TAHA_PIVOT_MODEL_MQH

//+------------------------------------------------------------------+
//| TAHA_LAB_EA                                                       |
//| Module 01: Mechanical Pivot Identification                       |
//| Class: CPivotModel                                               |
//| Strategy Version: 1.0                                            |
//+------------------------------------------------------------------+

enum ENUM_PIVOT_TYPE
{
   PIVOT_NONE = 0,
   PIVOT_HIGH = 1,
   PIVOT_LOW  = 2
};

//+------------------------------------------------------------------+
//| Confirmed Pivot Data Model                                       |
//+------------------------------------------------------------------+

class CPivotModel
{
private:

   ENUM_PIVOT_TYPE m_type;
   double          m_price;
   datetime        m_pivotTime;
   datetime        m_confirmationTime;
   bool            m_confirmed;

public:

   CPivotModel()
   {
      Reset();
   }

   // Reset model to an invalid state.

   void Reset()
   {
      m_type             = PIVOT_NONE;
      m_price            = 0.0;
      m_pivotTime        = 0;
      m_confirmationTime = 0;
      m_confirmed        = false;
   }

   // Initialize a confirmed pivot.

   bool Initialize(
      const ENUM_PIVOT_TYPE type,
      const double price,
      const datetime pivotTime,
      const datetime confirmationTime
   )
   {
      Reset();

      if(type != PIVOT_HIGH && type != PIVOT_LOW)
         return false;

      if(!MathIsValidNumber(price))
         return false;

      if(price <= 0.0)
         return false;

      if(pivotTime <= 0)
         return false;

      if(confirmationTime <= pivotTime)
         return false;

      m_type             = type;
      m_price            = price;
      m_pivotTime        = pivotTime;
      m_confirmationTime = confirmationTime;
      m_confirmed        = true;

      return true;
   }

   ENUM_PIVOT_TYPE GetType() const
   {
      return m_type;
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

   bool IsConfirmed() const
   {
      return m_confirmed;
   }
};

#endif