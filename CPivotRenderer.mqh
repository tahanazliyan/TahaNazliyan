#ifndef TAHA_PIVOT_RENDERER_MQH
#define TAHA_PIVOT_RENDERER_MQH

//+------------------------------------------------------------------+
//| TAHA_LAB_EA                                                       |
//| Module 01: Pivot Visualization                                   |
//| Class: CPivotRenderer                                            |
//| Strategy Version: 1.0                                            |
//+------------------------------------------------------------------+

#include "CPivotModel.mqh"
#include "../Structure/CStructureLevel.mqh"

//+------------------------------------------------------------------+

class CPivotRenderer
{
private:

   long   m_chartId;
   string m_prefix;

   color  m_highColor;
   color  m_lowColor;

   int    m_markerSize;
   int    m_offsetPoints;

   // Create stable object name.

   string BuildName(const CPivotModel &pivot)
   {
      string typeName =
         pivot.GetType() == PIVOT_HIGH ?
         "HIGH" : "LOW";

      return m_prefix +
             typeName + "_" +
             IntegerToString((long)pivot.GetPivotTime());
   }

public:

   CPivotRenderer()
   {
      m_chartId = 0;
      m_prefix = "TAHA_PIVOT_";

      m_highColor = clrRed;
      m_lowColor = clrLime;

      m_markerSize = 2;
      m_offsetPoints = 100;
   }

   // Configure visualization.

   void Configure(
      const long chartId,
      const string prefix,
      const color highColor,
      const color lowColor,
      const int markerSize,
      const int offsetPoints
   )
   {
      m_chartId = chartId;
      m_prefix = prefix;

      m_highColor = highColor;
      m_lowColor = lowColor;

      m_markerSize = MathMax(1, markerSize);
      m_offsetPoints = MathMax(0, offsetPoints);
   }

   // Draw one confirmed pivot.

   bool Draw(const CPivotModel &pivot)
   {
      if(!pivot.IsConfirmed())
         return false;

      if(pivot.GetType() != PIVOT_HIGH &&
         pivot.GetType() != PIVOT_LOW)
         return false;

      string name = BuildName(pivot);

      // Avoid duplicate objects.

      if(ObjectFind(m_chartId, name) >= 0)
         return true;

      double point = SymbolInfoDouble(
         ChartSymbol(m_chartId),
         SYMBOL_POINT
      );

      if(point <= 0.0)
         return false;

      double offset = m_offsetPoints * point;

      double price =
         pivot.GetType() == PIVOT_HIGH ?
         pivot.GetPrice() + offset :
         pivot.GetPrice() - offset;

      if(!ObjectCreate(
         m_chartId,
         name,
         OBJ_ARROW,
         0,
         pivot.GetPivotTime(),
         price
      ))
         return false;

      int arrowCode =
         pivot.GetType() == PIVOT_HIGH ?
         119 : 119;

      color markerColor =
         pivot.GetType() == PIVOT_HIGH ?
         m_highColor : m_lowColor;

      bool configured =
         ObjectSetInteger(m_chartId,name,OBJPROP_ARROWCODE,arrowCode) &&
         ObjectSetInteger(m_chartId,name,OBJPROP_COLOR,markerColor) &&
         ObjectSetInteger(m_chartId,name,OBJPROP_WIDTH,m_markerSize) &&
         ObjectSetInteger(m_chartId,name,OBJPROP_SELECTABLE,false) &&
         ObjectSetInteger(m_chartId,name,OBJPROP_HIDDEN,true);

      if(!configured)
      {
         int error=GetLastError();

         Print("[ERROR] Pivot object configuration failed: ",
               name," | Error=",error);

         if(!ObjectDelete(m_chartId,name))
            Print("[ERROR] Pivot cleanup failed: ",name,
                  " | Error=",GetLastError());

         return false;
      }
      return true;
   }

   // Remove only objects owned by this renderer.

   bool Clear()
   {
      ResetLastError();

      int deleted=ObjectsDeleteAll(
         m_chartId,
         m_prefix
      );

      if(deleted<0)
      {
         Print("[ERROR] Pivot object cleanup failed | Prefix=",
               m_prefix," | Error=",GetLastError());

         return false;
      }

      return true;
   }

   // Draw structural label.

   bool DrawLabel(const CPivotModel &pivot, ENUM_STRUCTURE_LABEL label)
   {
      if(!pivot.IsConfirmed())
         return false;

      if(label == LABEL_NONE)
         return true;

      string labelText = "";
      switch(label)
      {
         case LABEL_HH: labelText = "HH"; break;
         case LABEL_LH: labelText = "LH"; break;
         case LABEL_EH: labelText = "EH"; break;
         case LABEL_HL: labelText = "HL"; break;
         case LABEL_LL: labelText = "LL"; break;
         case LABEL_EL: labelText = "EL"; break;
         default: return true;
      }

      string name = BuildName(pivot) + "_LBL";

      if(ObjectFind(m_chartId, name) >= 0)
         return true;

      double point = SymbolInfoDouble(
         ChartSymbol(m_chartId),
         SYMBOL_POINT
      );

      if(point <= 0.0)
         return false;

      double offset = m_offsetPoints * point;

      double price =
         pivot.GetType() == PIVOT_HIGH ?
         pivot.GetPrice() + offset :
         pivot.GetPrice() - offset;

      if(!ObjectCreate(
         m_chartId,
         name,
         OBJ_TEXT,
         0,
         pivot.GetPivotTime(),
         price
      ))
         return false;

      color labelColor =
         pivot.GetType() == PIVOT_HIGH ?
         m_highColor : m_lowColor;

      bool configured =
         ObjectSetString(m_chartId, name, OBJPROP_TEXT, labelText) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_COLOR, labelColor) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_FONTSIZE, 8) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_ANCHOR, ANCHOR_BOTTOM) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_SELECTABLE, false) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_HIDDEN, true);

      if(!configured)
      {
         Print("[ERROR] Label object configuration failed: ",
               name, " | Error=", GetLastError());
         ObjectDelete(m_chartId, name);
         return false;
      }

      if(pivot.GetType() == PIVOT_LOW)
      {
         ObjectSetInteger(m_chartId, name, OBJPROP_ANCHOR, ANCHOR_TOP);
      }

      return true;
   }
};

#endif