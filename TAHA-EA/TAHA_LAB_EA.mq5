#property strict
#property version "1.10"
#property description "TAHA_LAB_EA - Structure Visualization v1.1"

#include "Core/Pivot/CPivotHistory.mqh"
#include "Core/Pivot/CPivotRenderer.mqh"
#include "Core/Structure/CStructureAnalyzer.mqh"
#include "Core/Structure/CStructureEventRenderer.mqh"

input int InpMaxHistoricalPivots=20;
input int InpMaxBarsToScan=5000;
input int InpTimerSeconds=10;
input bool InpEnableObservability = false;

input color InpPivotHighColor=clrRed;
input color InpPivotLowColor=clrLime;
input int InpMarkerSize=2;
input int InpOffsetPoints=100;

CPivotHistory g_history;
CPivotRenderer g_renderer;
CStructureAnalyzer g_analyzer;
CStructureEventRenderer g_eventRenderer;

datetime g_lastBarTime=0;

void RunObservabilityDiagnostics()
{
   if(!InpEnableObservability) return;

   Print("TAHA_OBSERVABILITY | Starting chart object inspection...");

   long chartId = ChartID();
   int total = ObjectsTotal(chartId, 0, -1);
   int foundLabels = 0;
   int foundMarkers = 0;

   for(int i = 0; i < total; i++)
   {
      string name = ObjectName(chartId, i, 0, -1);
      if(StringFind(name, "TAHA_EA_PIVOT_") == 0)
      {
         long type = ObjectGetInteger(chartId, name, OBJPROP_TYPE);
         datetime time = (datetime)ObjectGetInteger(chartId, name, OBJPROP_TIME);
         double price = ObjectGetDouble(chartId, name, OBJPROP_PRICE);
         
         if(type == OBJ_TEXT)
         {
            string text = ObjectGetString(chartId, name, OBJPROP_TEXT);
            PrintFormat("TAHA_OBJECT|LABEL|Name=%s|Text=%s|Time=%s|Price=%.5f", 
                        name, text, TimeToString(time), price);
            foundLabels++;
         }
         else if(type == OBJ_ARROW)
         {
            PrintFormat("TAHA_OBJECT|MARKER|Name=%s|Time=%s|Price=%.5f", 
                        name, TimeToString(time), price);
            foundMarkers++;
         }
      }
   }

   PrintFormat("TAHA_OBSERVABILITY|SUMMARY|Markers=%d|Labels=%d", foundMarkers, foundLabels);

   // Capture Screenshot
   string screenshotName = "TAHA_OBSERVABILITY_CAPTURE.png";
   if(ChartScreenShot(chartId, screenshotName, 1280, 720))
   {
      Print("TAHA_OBSERVABILITY|SCREENSHOT|Success|File=" + screenshotName);
   }
   else
   {
      Print("TAHA_OBSERVABILITY|SCREENSHOT|Failed|Error=" + (string)GetLastError());
   }
}

bool RefreshPivots()
{
   CPivotModel pivots[];

   int count=g_history.Scan(
      _Symbol,
      PERIOD_CURRENT,
      InpMaxHistoricalPivots,
      InpMaxBarsToScan,
      pivots
   );

   if(count<0)
   {
      Print("[ERROR] Pivot history scan failed");
      return false;
   }

   g_renderer.Clear();
   g_eventRenderer.Clear();
   
   // 1. Classify Structure
   CStructureLevel levels[];
   if(!g_analyzer.ProcessStructure(pivots, levels))
   {
      Print("[ERROR] Structure classification failed");
   }
   // 2. Analyze for events (P1-C: Initial Structure + BOS)
   CStructureEvent events[];
   int eventCount = g_analyzer.Analyze(_Symbol, PERIOD_CURRENT, InpMaxBarsToScan, events);

   if(eventCount < 0)
   {
      Print("[ERROR] Structure event analysis failed");
      return false;
   }

   if(eventCount != ArraySize(events))
   {
      Print("[ERROR] Structure event count mismatch: returned=",
            eventCount, " array_size=", ArraySize(events));
      return false;
   }
   
   int drawn=0;

   for(int i=0;i<count;i++)
   {
      // Draw Pivot Marker
      if(!g_renderer.Draw(pivots[i]))
      {
         Print("[ERROR] Pivot draw failed at index ",i);
         return false;
      }

      // Draw Structural Label if available
      if(i < ArraySize(levels))
      {
         g_renderer.DrawLabel(pivots[i], levels[i].GetLabel());
      }

      drawn++;
   }

   // 3. Render events (P1-C: Initial Structure + BOS)
   int eventsRendered = 0;
   if(eventCount > 0)
   {
      for(int i = 0; i < eventCount; i++)
      {
         ENUM_STRUCTURE_EVENT_TYPE eventType = events[i].GetType();

         if(eventType == INITIAL_STRUCTURE_BREAK)
         {
            if(g_eventRenderer.DrawInitialStructureBreak(events[i]))
               eventsRendered++;
         }
         else if(eventType == BULLISH_BOS || eventType == BEARISH_BOS)
         {
            if(g_eventRenderer.DrawBOS(events[i]))
               eventsRendered++;
         }
      }
   }
   
   ChartRedraw();

   Print("TAHA EA | PIVOTS=",count," | DRAWN=",drawn," | LEVELS=",ArraySize(levels)," | EVENTS=",eventCount," | RENDERED=",eventsRendered);

   return true;
}

int OnInit()
{
   if(InpMaxHistoricalPivots<=0 ||
      InpMaxBarsToScan<5 ||
      InpTimerSeconds<=0)
      return INIT_PARAMETERS_INCORRECT;

   g_renderer.Configure(
      ChartID(),
      "TAHA_EA_PIVOT_",
      InpPivotHighColor,
      InpPivotLowColor,
      InpMarkerSize,
      InpOffsetPoints
   );

   g_eventRenderer.Configure(ChartID(), "TAHA_STRUCTURE_");

   if(!RefreshPivots())
      return INIT_FAILED;

   RunObservabilityDiagnostics();
   g_lastBarTime=iTime(_Symbol,PERIOD_CURRENT,0);

   if(!EventSetTimer(InpTimerSeconds))
      return INIT_FAILED;

   Print("TAHA_LAB_EA Structure Visualization v1.1 initialized");

   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   g_renderer.Clear();
   g_eventRenderer.Clear();
}

void CheckNewBar()
{
   datetime current=iTime(_Symbol,PERIOD_CURRENT,0);

   if(current<=0 || current==g_lastBarTime)
      return;

   if(RefreshPivots())
      g_lastBarTime=current;
}

void OnTick()
{
   CheckNewBar();
}

void OnTimer()
{
   CheckNewBar();
}