#ifndef TAHA_STRUCTURE_EVENT_RENDERER_MQH
#define TAHA_STRUCTURE_EVENT_RENDERER_MQH

#include "CStructureEvent.mqh"

//+------------------------------------------------------------------+
//| TAHA_LAB_EA - Structure Event Renderer                           |
//| Renders Initial Structure Break events on chart                  |
//+------------------------------------------------------------------+

class CStructureEventRenderer
{
private:
   long m_chartId;
   string m_prefix;

   string BuildEventName(const CStructureEvent &event)
   {
      return m_prefix + "EVENT_" + IntegerToString((long)event.GetEventId()) +
             "_" + IntegerToString((long)event.GetBreakCandleTime());
   }

public:
   CStructureEventRenderer()
   {
      m_chartId = 0;
      m_prefix = "TAHA_STRUCTURE_";
   }

   void Configure(const long chartId, const string prefix)
   {
      m_chartId = chartId;
      m_prefix = prefix;
   }

   bool DrawInitialStructureBreak(const CStructureEvent &event)
   {
      if(!event.IsInitialized())
         return false;

      if(event.GetType() != INITIAL_STRUCTURE_BREAK)
         return false;

      string name = BuildEventName(event);

      if(ObjectFind(m_chartId, name) >= 0)
         return true;

      double point = SymbolInfoDouble(ChartSymbol(m_chartId), SYMBOL_POINT);
      if(point <= 0.0)
         return false;

      double offset = 200 * point;
      datetime breakTime = event.GetBreakCandleTime();
      double brokenPrice = event.GetBrokenLevelPrice();

      bool isBullish = (event.GetDirection() == STRUCTURE_BREAK_BULLISH);

      double arrowPrice = isBullish ? (brokenPrice + offset) : (brokenPrice - offset);

      if(!ObjectCreate(m_chartId, name, OBJ_ARROW, 0, breakTime, arrowPrice))
         return false;

      int arrowCode = isBullish ? 233 : 234;
      color arrowColor = isBullish ? clrDodgerBlue : clrOrangeRed;

      bool configured =
         ObjectSetInteger(m_chartId, name, OBJPROP_ARROWCODE, arrowCode) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_COLOR, arrowColor) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_WIDTH, 3) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_SELECTABLE, false) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_HIDDEN, true);

      if(!configured)
      {
         ObjectDelete(m_chartId, name);
         return false;
      }

      // Add text label
      string labelName = name + "_LBL";
      if(ObjectFind(m_chartId, labelName) >= 0)
         return true;

      string labelText = isBullish ? "INITIAL BULLISH" : "INITIAL BEARISH";
      double labelPrice = isBullish ? (brokenPrice + offset * 2) : (brokenPrice - offset * 2);

      if(!ObjectCreate(m_chartId, labelName, OBJ_TEXT, 0, breakTime, labelPrice))
      {
         ObjectDelete(m_chartId, name);
         return false;
      }

      bool labelConfigured =
         ObjectSetInteger(m_chartId, labelName, OBJPROP_COLOR, arrowColor) &&
         ObjectSetInteger(m_chartId, labelName, OBJPROP_FONTSIZE, 8) &&
         ObjectSetInteger(m_chartId, labelName, OBJPROP_SELECTABLE, false) &&
         ObjectSetInteger(m_chartId, labelName, OBJPROP_HIDDEN, true) &&
         ObjectSetString(m_chartId, labelName, OBJPROP_TEXT, labelText) &&
         ObjectSetString(m_chartId, labelName, OBJPROP_FONT, "Arial");

      if(!labelConfigured)
      {
         ObjectDelete(m_chartId, labelName);
         ObjectDelete(m_chartId, name);
         return false;
      }

      return true;
   }

   bool DrawBOS(const CStructureEvent &event)
   {
      if(!event.IsInitialized())
         return false;

      ENUM_STRUCTURE_EVENT_TYPE type = event.GetType();
      if(type != BULLISH_BOS && type != BEARISH_BOS)
         return false;

      datetime pivotTime = event.GetBrokenPivotTime();
      datetime breakTime = event.GetBreakCandleTime();
      double brokenPrice = event.GetBrokenLevelPrice();

      if(pivotTime <= 0 || breakTime <= pivotTime ||
         !MathIsValidNumber(brokenPrice) || brokenPrice <= 0.0)
         return false;

      double point = SymbolInfoDouble(ChartSymbol(m_chartId), SYMBOL_POINT);
      if(point <= 0.0)
         return false;

      bool isBullish = (type == BULLISH_BOS);
      color eventColor = isBullish ? clrLimeGreen : clrTomato;
      double arrowPrice = isBullish
         ? brokenPrice + 150 * point
         : brokenPrice - 150 * point;

      string name = BuildEventName(event);
      string lineName = name + "_LINE";
      string labelName = name + "_LBL";

      // Recreate the complete set so repeated calls cannot leave stale objects.
      if(ObjectFind(m_chartId, name) >= 0 &&
         !ObjectDelete(m_chartId, name))
         return false;
      if(ObjectFind(m_chartId, lineName) >= 0 &&
         !ObjectDelete(m_chartId, lineName))
         return false;
      if(ObjectFind(m_chartId, labelName) >= 0 &&
         !ObjectDelete(m_chartId, labelName))
         return false;

      if(!ObjectCreate(m_chartId, name, OBJ_ARROW, 0, breakTime, arrowPrice))
         return false;

      bool arrowConfigured =
         ObjectSetInteger(m_chartId, name, OBJPROP_ARROWCODE, isBullish ? 241 : 242) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_COLOR, eventColor) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_WIDTH, 2) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_SELECTABLE, false) &&
         ObjectSetInteger(m_chartId, name, OBJPROP_HIDDEN, true);

      if(!arrowConfigured)
      {
         ObjectDelete(m_chartId, name);
         return false;
      }

      if(!ObjectCreate(m_chartId, lineName, OBJ_TREND, 0,
                       pivotTime, brokenPrice, breakTime, brokenPrice))
      {
         ObjectDelete(m_chartId, name);
         return false;
      }

      bool lineConfigured =
         ObjectSetInteger(m_chartId, lineName, OBJPROP_COLOR, eventColor) &&
         ObjectSetInteger(m_chartId, lineName, OBJPROP_STYLE, STYLE_DOT) &&
         ObjectSetInteger(m_chartId, lineName, OBJPROP_WIDTH, 1) &&
         ObjectSetInteger(m_chartId, lineName, OBJPROP_RAY_LEFT, false) &&
         ObjectSetInteger(m_chartId, lineName, OBJPROP_RAY_RIGHT, false) &&
         ObjectSetInteger(m_chartId, lineName, OBJPROP_SELECTABLE, false) &&
         ObjectSetInteger(m_chartId, lineName, OBJPROP_HIDDEN, true);

      if(!lineConfigured)
      {
         ObjectDelete(m_chartId, lineName);
         ObjectDelete(m_chartId, name);
         return false;
      }

      datetime middleTime = pivotTime + (breakTime - pivotTime) / 2;
      if(!ObjectCreate(m_chartId, labelName, OBJ_TEXT, 0, middleTime, brokenPrice))
      {
         ObjectDelete(m_chartId, lineName);
         ObjectDelete(m_chartId, name);
         return false;
      }

      bool labelConfigured =
         ObjectSetInteger(m_chartId, labelName, OBJPROP_COLOR, eventColor) &&
         ObjectSetInteger(m_chartId, labelName, OBJPROP_FONTSIZE, 8) &&
         ObjectSetInteger(m_chartId, labelName, OBJPROP_ANCHOR, ANCHOR_LOWER) &&
         ObjectSetInteger(m_chartId, labelName, OBJPROP_SELECTABLE, false) &&
         ObjectSetInteger(m_chartId, labelName, OBJPROP_HIDDEN, true) &&
         ObjectSetString(m_chartId, labelName, OBJPROP_TEXT, "BOS") &&
         ObjectSetString(m_chartId, labelName, OBJPROP_FONT, "Arial");

      if(!labelConfigured)
      {
         ObjectDelete(m_chartId, labelName);
         ObjectDelete(m_chartId, lineName);
         ObjectDelete(m_chartId, name);
         return false;
      }

      return true;
   }

   bool Clear()
   {
      int deleted = ObjectsDeleteAll(m_chartId, m_prefix);
      return (deleted >= 0);
   }
};

#endif
